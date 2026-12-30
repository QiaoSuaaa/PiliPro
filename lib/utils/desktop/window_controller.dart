import 'dart:async' show Timer;
import 'dart:ffi' as ffi;
import 'dart:io' show Platform;

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/desktop/tray_controller.dart';
import 'package:PiliPlus/utils/device_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:ffi/ffi.dart' as pkg_ffi;
import 'package:nativeapi/nativeapi.dart';

const _gwOwner = 4;

typedef _EnumWindowsProcNative = ffi.Int32 Function(
  ffi.IntPtr hwnd,
  ffi.IntPtr lParam,
);

List<int>? _collectedTopLevelWindows;

/// 枚举顶层窗口的静态回调，供 Win32 EnumWindows 同步收集窗口句柄。
int _collectTopLevelWindow(int hwnd, int lParam) {
  _collectedTopLevelWindows?.add(hwnd);
  return 1;
}

/// 封装查找 Windows 主窗口所需的最小 Win32 API 绑定。
class _Win32HostWindowApi {
  _Win32HostWindowApi._() {
    final user32 = ffi.DynamicLibrary.open('user32.dll');
    final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
    enumWindows = user32
        .lookupFunction<
          ffi.Int32 Function(
            ffi.Pointer<ffi.NativeFunction<_EnumWindowsProcNative>>,
            ffi.IntPtr,
          ),
          int Function(
            ffi.Pointer<ffi.NativeFunction<_EnumWindowsProcNative>>,
            int,
          )
        >('EnumWindows');
    findWindowEx = user32
        .lookupFunction<
          ffi.IntPtr Function(
            ffi.IntPtr,
            ffi.IntPtr,
            ffi.Pointer<pkg_ffi.Utf16>,
            ffi.Pointer<pkg_ffi.Utf16>,
          ),
          int Function(
            int,
            int,
            ffi.Pointer<pkg_ffi.Utf16>,
            ffi.Pointer<pkg_ffi.Utf16>,
          )
        >('FindWindowExW');
    getWindowThreadProcessId = user32
        .lookupFunction<
          ffi.Uint32 Function(ffi.IntPtr, ffi.Pointer<ffi.Uint32>),
          int Function(int, ffi.Pointer<ffi.Uint32>)
        >('GetWindowThreadProcessId');
    getWindow = user32
        .lookupFunction<
          ffi.IntPtr Function(ffi.IntPtr, ffi.Uint32),
          int Function(int, int)
        >('GetWindow');
    getCurrentProcessId = kernel32
        .lookupFunction<ffi.Uint32 Function(), int Function()>(
          'GetCurrentProcessId',
        );
  }

  static final _Win32HostWindowApi instance = _Win32HostWindowApi._();

  late final int Function(
    ffi.Pointer<ffi.NativeFunction<_EnumWindowsProcNative>>,
    int,
  )
  enumWindows;
  late final int Function(
    int,
    int,
    ffi.Pointer<pkg_ffi.Utf16>,
    ffi.Pointer<pkg_ffi.Utf16>,
  )
  findWindowEx;
  late final int Function(int, ffi.Pointer<ffi.Uint32>)
  getWindowThreadProcessId;
  late final int Function(int, int) getWindow;
  late final int Function() getCurrentProcessId;
}

/// 在 Windows 上精确查找本进程中承载 FLUTTERVIEW 的顶层主窗口句柄。
///
/// 当主窗口尚未显示时，nativeapi 的 WindowManager.getCurrent() 会按 Z-order
/// 回退枚举隐藏顶层窗口，容易误选中 GDI+ Hook Window Class 等系统/插件隐藏窗口，
/// 从而把空壳窗口显示出来导致启动白屏。
int _findWindowsFlutterHostHwnd() {
  if (!Platform.isWindows) return 0;
  final api = _Win32HostWindowApi.instance;
  final selfPid = api.getCurrentProcessId();
  final windows = _collectedTopLevelWindows = <int>[];
  try {
    api.enumWindows(
      ffi.Pointer.fromFunction<_EnumWindowsProcNative>(
        _collectTopLevelWindow,
        0,
      ),
      0,
    );
  } finally {
    _collectedTopLevelWindows = null;
  }

  return pkg_ffi.using((arena) {
    final viewClass = 'FLUTTERVIEW'.toNativeUtf16(allocator: arena);
    final processId = arena<ffi.Uint32>();
    for (final hwnd in windows) {
      api.getWindowThreadProcessId(hwnd, processId);
      if (processId.value != selfPid) continue;
      if (api.getWindow(hwnd, _gwOwner) != 0) continue;
      if (api.findWindowEx(hwnd, 0, viewClass, ffi.nullptr) != 0) {
        return hwnd;
      }
    }
    return 0;
  });
}

class WindowController {
  WindowController._();
  static WindowController get instance => _instance;
  static final WindowController _instance = WindowController._();

  int? _windowId;
  Window? _window;
  Window? get window => _window;

  double? _opacity;

  final _setting = GStorage.setting;
  bool _isMaximized = false;
  set windowMaximizedPref(bool value) {
    _setting.put(SettingBoxKey.isWindowMaximized, value);
  }

  Timer? _moveTimer;
  Timer? _resizeTimer;
  static const _kDuration = Duration(milliseconds: 200);

  late bool minimizeOnExit = Pref.minimizeOnExit;
  late bool pauseOnMinimize = Pref.pauseOnMinimize;
  late bool isPlaying = false;

  /// 获取当前应用的桌面主窗口。
  ///
  /// Windows 平台优先通过承载 FLUTTERVIEW 子窗口的 HWND 精确绑定，
  /// 避免在窗口尚未显示时被 WindowManager.getCurrent() 误选为 GDI+/IME 等隐藏辅助窗口。
  static Window? getMainWindow() {
    if (Platform.isWindows) {
      final hwnd = _findWindowsFlutterHostHwnd();
      if (hwnd != 0) {
        final hostWindow = Window.createWithNativeWindow(
          ffi.Pointer<ffi.Void>.fromAddress(hwnd),
        );
        if (hostWindow != null) return hostWindow;
      }
    }
    return WindowManager.instance.getCurrent();
  }

  /// 初始化桌面窗口事件监听并同步当前最大化状态。
  void init() {
    assert(_window == null);

    final window = getMainWindow();
    if (window == null) return;
    _window = window;
    _windowId = window.addListener(_windowListener);
    _isMaximized = window.isMaximized;
  }

  void _windowListener(WindowEvent event) {
    switch (event) {
      case WindowFocusedEvent():
        // https://github.com/leanflutter/window_manager/issues/571
        _setOpacityOnWindows(1.0);
        break;
      case WindowBlurredEvent():
        break;
      case WindowMinimizedEvent():
        break;
      case WindowMaximizedEvent():
        windowMaximizedPref = _isMaximized = true;
        break;
      case WindowRestoredEvent():
        if (_isMaximized) {
          windowMaximizedPref = _isMaximized = false;
        }
        break;
      case WindowMovedEvent():
        _moveTimer?.cancel();
        _moveTimer = Timer(_kDuration, onWindowMoved);
        break;
      case WindowResizedEvent():
        _resizeTimer?.cancel();
        _resizeTimer = Timer(_kDuration, onWindowResized);
        break;
      case WindowCreatedEvent():
        break;
      case WindowClosedEvent():
        break;
      case WindowEnteredFullScreenEvent():
        break;
      case WindowExitedFullScreenEvent():
        break;
      case WindowCloseRequestedEvent():
        event.request.cancel();
        if (TrayController.instance.showTrayIcon && minimizeOnExit) {
          _hide();
        } else {
          onClose();
        }
        break;
      case WindowPropertyChangedEvent():
        break;
      case WindowOcclusionChangedEvent():
        break;
      case WindowDockedEvent():
        break;
      case WindowUndockedEvent():
        break;
      case WindowScaleFactorChangedEvent():
        break;
      case WindowDismissRequestedEvent():
        break;
      case WindowModifiersChangedEvent():
        break;
    }
  }

  void onWindowMoved() {
    final window = _window;
    if (window == null) return;
    if (PlPlayerController.instance?.updatePipBounds(window) ?? false) {
      return;
    }
    final position = window.position;
    _setting.put(SettingBoxKey.windowPosition, [position.x, position.y]);
  }

  void onWindowResized() {
    final window = _window;
    if (window == null) return;
    if (PlPlayerController.instance?.updatePipBounds(window) ?? false) {
      return;
    }
    final bounds = window.bounds;
    _setting.putAll({
      SettingBoxKey.windowSize: [bounds.width, bounds.height],
      SettingBoxKey.windowPosition: [bounds.x, bounds.y],
    });
  }

  void _playIfNeeded() {
    if (pauseOnMinimize && isPlaying) {
      PlPlayerController.instance?.play();
    }
  }

  void _pauseIfNeeded() {
    if (pauseOnMinimize) {
      if (PlPlayerController.instance case final player?) {
        if (isPlaying = player.playerStatus.isPlaying) {
          player.pause();
        }
      } else {
        isPlaying = false;
      }
    }
  }

  Future<void> onClose() async {
    await GStorage.compact();
    await GStorage.close();
    TrayController.instance.dispose();
    DeviceUtils.exitApp();
  }

  void _setOpacityOnWindows(double opacity) {
    if (Platform.isWindows && _opacity != opacity) {
      _opacity = opacity;
      _window?.opacity = opacity;
    }
  }

  void _hide() {
    _pauseIfNeeded();
    // https://github.com/leanflutter/window_manager/issues/571
    _setOpacityOnWindows(0.0);
    _window?.hide();
  }

  void show() {
    _window
      ?..show()
      ..focus();
    _playIfNeeded();
  }

  void toggleVisibility() {
    final window = _window;
    if (window == null) return;
    window.isVisible ? _hide() : show();
  }

  void dispose() {
    _moveTimer?.cancel();
    _resizeTimer?.cancel();
    _window?.removeListener(_windowId!);
    _window = null;
  }
}
