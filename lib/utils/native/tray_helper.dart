import 'dart:async';
import 'dart:io';
import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/utils/native/window_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tray_manager/tray_manager.dart' as tm;
import 'package:url_launcher/url_launcher.dart';

enum TrayEntry {
  open,
  quit,
  hide,
  endAlist,
  startAlist,
  openGUI,
}

tm.TrayIcon? _trayIcon;
tm.Image? _trayIconImage;
tm.Menu? _trayMenu;
List<(tm.MenuItem, tm.ListenerId)> _trayMenuItems = const [];
void Function(TrayEntry entry)? _onTrayMenuItemClick;
bool _isAlistRunning = false;

tm.TrayIcon? get trayIcon => _trayIcon;

void setTrayMenuItemClickHandler(void Function(TrayEntry entry)? handler) {
  _onTrayMenuItemClick = handler;
}

(tm.MenuItem, tm.ListenerId)? _createMenuItem(TrayEntry entry, String label) {
  final item =
      tm.MenuItem.createWithLabelAndType(label, tm.MenuItemType.normal);
  if (item == null) {
    debugPrint('Failed to create tray menu item: $label');
    return null;
  }
  final listenerId = item.addListener((event) {
    if (event is tm.MenuItemClickedEvent) {
      _onTrayMenuItemClick?.call(entry);
    }
  });
  return (item, listenerId);
}

void _disposeMenuLater(
  tm.Menu? menu,
  List<(tm.MenuItem, tm.ListenerId)> items,
) {
  if (menu == null && items.isEmpty) {
    return;
  }
  // Defer disposal past the current native click callback so a clicked item
  // outlives the event that triggered the menu rebuild.
  Timer.run(() {
    for (final (item, listenerId) in items) {
      item.removeListener(listenerId);
      item.dispose();
    }
    menu?.dispose();
  });
}

void _applyContextMenu(List<(tm.MenuItem, tm.ListenerId)> items) {
  final icon = _trayIcon;
  if (icon == null) {
    _disposeMenuLater(null, items);
    return;
  }
  final menu = tm.Menu.create();
  if (menu == null) {
    _disposeMenuLater(null, items);
    return;
  }
  for (final (item, _) in items) {
    menu.addItem(item);
  }
  icon.setContextMenu(menu);
  icon.setContextMenuTrigger(tm.ContextMenuTrigger.rightClicked);
  final oldMenu = _trayMenu;
  final oldItems = _trayMenuItems;
  _trayMenu = menu;
  _trayMenuItems = items;
  _disposeMenuLater(oldMenu, oldItems);
}

Future<void> initTray() async {
  if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
    return;
  }
  final icon = _trayIcon ??= tm.TrayIcon.create();
  if (icon == null) {
    return;
  }
  final iconPath =
      Platform.isWindows ? 'assets/alisthelper.ico' : 'assets/alisthelper.png';
  final loadedIcon = tm.ImageAsset.fromAsset(iconPath);
  if (loadedIcon != null) {
    icon.icon = loadedIcon;
    _trayIconImage?.dispose();
    _trayIconImage = loadedIcon;
  } else {
    debugPrint('Failed to load tray icon asset: $iconPath');
  }

  await changeTray(_isAlistRunning);
  icon.setVisible(true);
}

Future<void> changeTray(bool isRunning) async {
  _isAlistRunning = isRunning;
  final icon = _trayIcon;
  if (icon == null) {
    return;
  }
  final items = <(tm.MenuItem, tm.ListenerId)>[
    ?_createMenuItem(TrayEntry.open, t.tray.open),
    if (isRunning) ...[
      ?_createMenuItem(TrayEntry.endAlist, t.tray.endAlist),
      ?_createMenuItem(TrayEntry.openGUI, t.tray.openGUI),
    ] else
      ?_createMenuItem(TrayEntry.startAlist, t.tray.startAlist),
    ?_createMenuItem(TrayEntry.hide, t.tray.hide),
    ?_createMenuItem(TrayEntry.quit, t.tray.quit),
  ];
  _applyContextMenu(items);
  icon.setTooltip(t.tray.tooltip);
}

Future<void> refreshTray() => changeTray(_isAlistRunning);

Future<void> hideToTray() async {
  final window = getMainWindow();
  if (window == null) {
    return;
  }
  window.hide();
  if (Platform.isMacOS) {
    // This will crash on Windows
    // https://github.com/localsend/localsend/issues/32
    window.isVisibleInTaskbar = false;
  }
}

Future<void> showFromTray() async {
  final window = getMainWindow();
  if (window == null) {
    return;
  }
  if (window.isMinimized) {
    window.restore();
  }
  window.show();
  window.focus();
  if (Platform.isMacOS) {
    // This will crash on Windows
    // https://github.com/localsend/localsend/issues/32
    window.isVisibleInTaskbar = true;
  }
}

Future<void> startAlist(WidgetRef ref) async {
  final alistNotifier = ref.watch(alistProvider.notifier);
  alistNotifier.startAlist();
}

Future<void> endAlist(WidgetRef ref) async {
  final alistNotifier = ref.watch(alistProvider.notifier);
  alistNotifier.endAlist();
}

Future<void> openGUI(WidgetRef ref) async {
  final alistState = ref.watch(alistProvider);
  final Uri url = Uri.parse(alistState.url);
  if (!await launchUrl(url)) {
    throw Exception('Could not launch the $url');
  }
}
