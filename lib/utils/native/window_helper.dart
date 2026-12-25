import 'dart:ffi';
import 'dart:io';

import 'package:window_manager/window_manager.dart';

Window? _mainWindow;

/// Returns the application's primary native [Window], caching the resolved
/// handle so calls continue to work while the window is hidden or inactive.
///
/// On Windows, `WindowManager.instance.getCurrent()` relies on
/// `GetActiveWindow()`, which returns `null` whenever the window is hidden at
/// launch or minimized to the system tray. In that case this falls back to
/// finding the process's sole top-level window hosting a `FLUTTERVIEW`.
Window? getMainWindow() {
  final cached = _mainWindow;
  if (cached != null) {
    return cached;
  }

  Window? window = WindowManager.instance.getCurrent();
  if (window == null) {
    final all = WindowManager.instance.getAll();
    if (all.isNotEmpty) {
      window = all.first;
      for (var i = 1; i < all.length; i++) {
        all[i].dispose();
      }
    }
  }

  if (window == null && Platform.isWindows) {
    final hwnd = _findSoleFlutterHostWindow();
    if (hwnd != 0) {
      window = Window.createWithNativeWindow(Pointer<Void>.fromAddress(hwnd));
    }
  }

  if (window != null) {
    _mainWindow = window;
  }
  return window;
}

const int _gwOwner = 4;
const int _heapZeroMemory = 0x00000008;

typedef _EnumWindowsProcNative = Int32 Function(IntPtr hwnd, IntPtr lParam);

List<int>? _collectedWindows;

int _collectWindow(int hwnd, int lParam) {
  _collectedWindows?.add(hwnd);
  return 1;
}

int _findSoleFlutterHostWindow() {
  if (!Platform.isWindows) {
    return 0;
  }
  final api = _Win32WindowApi.instance;
  final selfPid = api.getCurrentProcessId();
  final heap = api.getProcessHeap();
  if (heap == nullptr) {
    return 0;
  }

  const className = 'FLUTTERVIEW';
  final viewClass = api
      .heapAlloc(heap, _heapZeroMemory, (className.length + 1) * 2)
      .cast<Uint16>();
  final processId = api.heapAlloc(heap, _heapZeroMemory, 4).cast<Uint32>();
  try {
    if (viewClass == nullptr || processId == nullptr) {
      return 0;
    }
    for (var i = 0; i < className.length; i++) {
      viewClass[i] = className.codeUnitAt(i);
    }
    viewClass[className.length] = 0;

    var found = 0;
    for (final hwnd in _enumTopLevelWindows(api)) {
      api.getWindowThreadProcessId(hwnd, processId);
      if (processId.value != selfPid) {
        continue;
      }
      if (api.getWindow(hwnd, _gwOwner) != 0) {
        continue;
      }
      if (api.findWindowEx(hwnd, 0, viewClass, nullptr) == 0) {
        continue;
      }
      if (found != 0) {
        return 0;
      }
      found = hwnd;
    }
    return found;
  } finally {
    if (viewClass != nullptr) {
      api.heapFree(heap, 0, viewClass.cast());
    }
    if (processId != nullptr) {
      api.heapFree(heap, 0, processId.cast());
    }
  }
}

List<int> _enumTopLevelWindows(_Win32WindowApi api) {
  final windows = _collectedWindows = <int>[];
  try {
    api.enumWindows(
      Pointer.fromFunction<_EnumWindowsProcNative>(_collectWindow, 0),
      0,
    );
    return windows;
  } finally {
    _collectedWindows = null;
  }
}

class _Win32WindowApi {
  _Win32WindowApi._() {
    final user32 = DynamicLibrary.open('user32.dll');
    final kernel32 = DynamicLibrary.open('kernel32.dll');

    enumWindows = user32.lookupFunction<
        Int32 Function(
          Pointer<NativeFunction<_EnumWindowsProcNative>>,
          IntPtr,
        ),
        int Function(Pointer<NativeFunction<_EnumWindowsProcNative>>, int)>(
      'EnumWindows',
    );
    findWindowEx = user32.lookupFunction<
        IntPtr Function(IntPtr, IntPtr, Pointer<Uint16>, Pointer<Uint16>),
        int Function(int, int, Pointer<Uint16>, Pointer<Uint16>)>(
      'FindWindowExW',
    );
    getWindowThreadProcessId = user32.lookupFunction<
        Uint32 Function(IntPtr, Pointer<Uint32>),
        int Function(int, Pointer<Uint32>)>(
      'GetWindowThreadProcessId',
    );
    getWindow = user32.lookupFunction<
        IntPtr Function(IntPtr, Uint32),
        int Function(int, int)>(
      'GetWindow',
    );
    getCurrentProcessId = kernel32.lookupFunction<
        Uint32 Function(),
        int Function()>(
      'GetCurrentProcessId',
    );
    getProcessHeap = kernel32.lookupFunction<
        Pointer<Void> Function(),
        Pointer<Void> Function()>(
      'GetProcessHeap',
    );
    heapAlloc = kernel32.lookupFunction<
        Pointer<Void> Function(Pointer<Void>, Uint32, Size),
        Pointer<Void> Function(Pointer<Void>, int, int)>(
      'HeapAlloc',
    );
    heapFree = kernel32.lookupFunction<
        Int32 Function(Pointer<Void>, Uint32, Pointer<Void>),
        int Function(Pointer<Void>, int, Pointer<Void>)>(
      'HeapFree',
    );
  }

  static final _Win32WindowApi instance = _Win32WindowApi._();

  late final int Function(Pointer<NativeFunction<_EnumWindowsProcNative>>, int)
      enumWindows;
  late final int Function(int, int, Pointer<Uint16>, Pointer<Uint16>)
      findWindowEx;
  late final int Function(int, Pointer<Uint32>) getWindowThreadProcessId;
  late final int Function(int, int) getWindow;
  late final int Function() getCurrentProcessId;
  late final Pointer<Void> Function() getProcessHeap;
  late final Pointer<Void> Function(Pointer<Void>, int, int) heapAlloc;
  late final int Function(Pointer<Void>, int, Pointer<Void>) heapFree;
}
