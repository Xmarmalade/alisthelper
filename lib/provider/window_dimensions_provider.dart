import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alisthelper/provider/persistence_provider.dart';
import 'package:alisthelper/utils/native/window_helper.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

class WindowDimensions {
  final Offset position;
  final Size size;

  WindowDimensions({
    required this.position,
    required this.size,
  });
}

final windowDimensionProvider = Provider<WindowDimensionsController>((ref) {
  return WindowDimensionsController(ref.watch(persistenceProvider));
});

const Size _minimalSize = Size(400, 500);
const Size _defaultSize = Size(900, 600);

class WindowDimensionsController {
  final PersistenceService _service;

  WindowDimensionsController(this._service);

  /// Sets window position & size according to saved settings.
  Future<void> initDimensionsConfiguration() async {
    final window = getMainWindow();
    if (window == null) {
      return;
    }
    window.minimumSize = _minimalSize.toNative();

    // load saved Window placement and preferences
    final useSavedPlacement = _service.getSaveWindowPlacement();
    final persistedDimensions = _service.getWindowLastDimensions();

    if (useSavedPlacement &&
        persistedDimensions != null &&
        await isInScreenBounds(
            persistedDimensions.position, persistedDimensions.size)) {
      window.setSize(persistedDimensions.size.toNative(), false);
      window.position = persistedDimensions.position.toNative();
    } else {
      final primaryDisplay = DisplayManager.instance.getPrimary();
      final double primaryWidth;
      try {
        primaryWidth = primaryDisplay?.digestedSize.width ?? 0;
      } finally {
        primaryDisplay?.dispose();
      }
      final hasEnoughWidthForDefaultSize = primaryWidth >= 1200;
      window.setSize(
        (hasEnoughWidthForDefaultSize ? _defaultSize : _minimalSize).toNative(),
        false,
      );
      window.center();
    }
  }

  Future<bool> isInScreenBounds(Offset windowPosition,
      [Size? windowSize]) async {
    final displays = DisplayManager.instance.getAll();
    try {
      final sumWidth = displays.fold(
          0.0,
          (previousValue, element) =>
              previousValue + element.digestedSize.width);
      final maxHeight = displays.fold(
        0.0,
        (previousValue, element) => previousValue > element.digestedSize.height
            ? previousValue
            : element.digestedSize.height,
      );
      return windowPosition.dx + (windowSize?.width ?? 0) < sumWidth &&
          windowPosition.dy + (windowSize?.height ?? 0) < maxHeight;
    } finally {
      for (final display in displays) {
        display.dispose();
      }
    }
  }

  Future<void> storeDimensions({
    required Offset windowOffset,
    required Size windowSize,
  }) async {
    if (await isInScreenBounds(windowOffset)) {
      await _service.setWindowOffsetX(windowOffset.dx);
      await _service.setWindowOffsetY(windowOffset.dy);
      await _service.setWindowHeight(windowSize.height);
      await _service.setWindowWidth(windowSize.width);
    }
  }

  Future<void> storePosition({required Offset windowOffset}) async {
    if (await isInScreenBounds(windowOffset)) {
      await _service.setWindowOffsetX(windowOffset.dx);
      await _service.setWindowOffsetY(windowOffset.dy);
    }
  }

  Future<void> storeSize({required Size windowSize}) async {
    await _service.setWindowHeight(windowSize.height);
    await _service.setWindowWidth(windowSize.width);
  }
}

extension on Display {
  Size get digestedSize {
    final rect = workArea.toRect();
    return rect.isEmpty ? size.toSize() : rect.size;
  }
}
