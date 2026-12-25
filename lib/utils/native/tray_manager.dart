import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tray_helper.dart';

class TrayWatcher extends ConsumerStatefulWidget {
  final Widget child;

  const TrayWatcher({required this.child, super.key});

  @override
  ConsumerState<TrayWatcher> createState() => _TrayWatcherState();
}

class _TrayWatcherState extends ConsumerState<TrayWatcher> {
  ListenerId? _trayListenerId;

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }

  @override
  void initState() {
    super.initState();
    setTrayMenuItemClickHandler(_handleMenuItemClick);
    _trayListenerId = trayIcon?.addListener(_handleTrayEvent);
  }

  @override
  void dispose() {
    final listenerId = _trayListenerId;
    if (listenerId != null) {
      trayIcon?.removeListener(listenerId);
    }
    setTrayMenuItemClickHandler(null);
    super.dispose();
  }

  Future<void> _handleTrayEvent(TrayIconEvent event) async {
    switch (event) {
      case TrayIconClickedEvent():
        if (Platform.isMacOS) {
          trayIcon?.openContextMenu();
        } else {
          await showFromTray();
        }
      case TrayIconRightClickedEvent():
      case TrayIconDoubleClickedEvent():
        break;
    }
  }

  Future<void> _handleMenuItemClick(TrayEntry entry) async {
    switch (entry) {
      case TrayEntry.open:
        await showFromTray();
      case TrayEntry.quit:
        await AlistNotifier.endAlistProcess();
        await RcloneNotifier.endRcloneProcess();
        exit(0);
      case TrayEntry.startAlist:
        await startAlist(ref);
      case TrayEntry.endAlist:
        await endAlist(ref);
      case TrayEntry.hide:
        await hideToTray();
      case TrayEntry.openGUI:
        await openGUI(ref);
    }
  }
}
