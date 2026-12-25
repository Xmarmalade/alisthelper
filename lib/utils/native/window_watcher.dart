import 'dart:async';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alisthelper/provider/window_dimensions_provider.dart';
import 'package:alisthelper/utils/native/window_helper.dart';
import 'package:window_manager/window_manager.dart';

class WindowWatcher extends ConsumerStatefulWidget {
  final Widget child;
  final VoidCallback onClose;

  const WindowWatcher({
    required this.child,
    required this.onClose,
    super.key,
  });

  @override
  ConsumerState<WindowWatcher> createState() => _WindowWatcherState();
}

class _WindowWatcherState extends ConsumerState<WindowWatcher> {
  static const Duration _saveBoundsDebounce = Duration(milliseconds: 400);

  WindowDimensionsController? _dimensionsController;
  Window? _window;
  ListenerId? _listenerId;
  Timer? _saveBoundsTimer;
  Offset? _pendingPosition;
  Size? _pendingSize;

  WindowDimensionsController _ensureDimensionsProvider() =>
      ref.watch(windowDimensionProvider);

  @override
  Widget build(BuildContext context) {
    _dimensionsController ??= _ensureDimensionsProvider();
    return widget.child;
  }

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      _window = getMainWindow();
      _listenerId = _window?.addListener(_handleWindowEvent);
    }
  }

  @override
  void dispose() {
    _saveBoundsTimer?.cancel();
    final listenerId = _listenerId;
    if (listenerId != null) {
      _window?.removeListener(listenerId);
    }
    super.dispose();
  }

  void _scheduleSaveBounds() {
    _saveBoundsTimer?.cancel();
    _saveBoundsTimer = Timer(_saveBoundsDebounce, () {
      unawaited(_flushPendingBounds());
    });
  }

  Future<void> _flushPendingBounds() async {
    final position = _pendingPosition;
    final size = _pendingSize;
    _pendingPosition = null;
    _pendingSize = null;

    if (position != null && size != null) {
      await _dimensionsController?.storeDimensions(
        windowOffset: position,
        windowSize: size,
      );
    } else if (position != null) {
      await _dimensionsController?.storePosition(windowOffset: position);
    } else if (size != null) {
      await _dimensionsController?.storeSize(windowSize: size);
    }
  }

  Future<void> _handleWindowEvent(WindowEvent event) async {
    final window = _window;
    if (window == null) {
      return;
    }

    switch (event) {
      case WindowMovedEvent(:final newPosition):
        _pendingPosition = newPosition.toOffset();
        _scheduleSaveBounds();
      case WindowResizedEvent(:final newSize):
        _pendingSize = newSize.toSize();
        _scheduleSaveBounds();
      case WindowCloseRequestedEvent():
        // always handle close actions manually
        event.request.cancel();
        _saveBoundsTimer?.cancel();
        _pendingPosition = null;
        _pendingSize = null;
        await _dimensionsController?.storeDimensions(
          windowOffset: window.position.toOffset(),
          windowSize: window.size.toSize(),
        );
        widget.onClose();
      case WindowFocusedEvent():
        if (mounted) {
          setState(() {});
        }
      default:
        break;
    }
  }
}
