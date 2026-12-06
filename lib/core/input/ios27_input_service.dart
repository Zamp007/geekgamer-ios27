import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class IOS27Capabilities {
  final String platform;
  final String osVersion;
  final int osMajorVersion;
  final bool ios27Compatible;
  final bool ios27NativePipelineActive;
  final bool supportsGCKeyboard;
  final bool supportsGCMouse;
  final bool supportsPointerLock;
  final bool keyboardConnected;
  final bool mouseConnected;
  final bool pointerLocked;

  const IOS27Capabilities({
    this.platform = 'iOS',
    this.osVersion = '27.0',
    this.osMajorVersion = 27,
    this.ios27Compatible = true,
    this.ios27NativePipelineActive = true,
    this.supportsGCKeyboard = true,
    this.supportsGCMouse = true,
    this.supportsPointerLock = true,
    this.keyboardConnected = false,
    this.mouseConnected = false,
    this.pointerLocked = false,
  });

  factory IOS27Capabilities.fromMap(Map<dynamic, dynamic> map) {
    return IOS27Capabilities(
      platform: map['platform']?.toString() ?? 'iOS',
      osVersion: map['osVersion']?.toString() ?? '27.0',
      osMajorVersion: (map['osMajorVersion'] as num?)?.toInt() ?? 27,
      ios27Compatible: map['ios27Compatible'] as bool? ?? true,
      ios27NativePipelineActive:
          map['ios27NativePipelineActive'] as bool? ?? true,
      supportsGCKeyboard: map['supportsGCKeyboard'] as bool? ?? true,
      supportsGCMouse: map['supportsGCMouse'] as bool? ?? true,
      supportsPointerLock: map['supportsPointerLock'] as bool? ?? true,
      keyboardConnected: map['keyboardConnected'] as bool? ?? false,
      mouseConnected: map['mouseConnected'] as bool? ?? false,
      pointerLocked: map['pointerLocked'] as bool? ?? false,
    );
  }
}

@immutable
class LiveInputEvent {
  final String source; // 'keyboard' | 'mouse' | 'gamepad'
  final String type;
  final String label;
  final int? hidUsage;
  final bool? pressed;
  final double deltaX;
  final double deltaY;
  final double axisX;
  final double axisY;
  final DateTime timestamp;

  const LiveInputEvent({
    required this.source,
    required this.type,
    required this.label,
    this.hidUsage,
    this.pressed,
    this.deltaX = 0,
    this.deltaY = 0,
    this.axisX = 0,
    this.axisY = 0,
    required this.timestamp,
  });
}

/// Bridges native iOS 27 `IOS27MouseKeyboardManager` (GCMouse/GCKeyboard/PointerLock)
/// and `GamepadController` (GCController) into Flutter's reactive input pipeline.
class IOS27InputService extends ChangeNotifier {
  static const _inputMethod = MethodChannel('com.geekwon.geekgamer/ios27_input');
  static const _inputEvents = EventChannel('com.geekwon.geekgamer/ios27_input_events');
  static const _gamepadMethod = MethodChannel('com.geekwon.geekgamer/gamepad');
  static const _gamepadEvents = EventChannel('com.geekwon.geekgamer/gamepad_events');

  IOS27Capabilities _capabilities = const IOS27Capabilities();
  bool _pointerLocked = false;
  bool _keyboardConnected = false;
  bool _mouseConnected = false;
  bool _gamepadConnected = false;
  String _keyboardVendor = 'Aguardando teclado...';
  String _mouseVendor = 'Aguardando mouse...';
  String _gamepadVendor = 'Nenhum controle MFi/HID';

  final Set<String> _pressedKeys = {};
  final Set<String> _pressedMouseButtons = {};
  final Set<String> _pressedGamepadButtons = {};
  final List<LiveInputEvent> _recentEvents = [];

  double _cursorX = 0.5;
  double _cursorY = 0.5;
  double _lastMouseDeltaX = 0;
  double _lastMouseDeltaY = 0;
  double _leftStickX = 0;
  double _leftStickY = 0;
  double _rightStickX = 0;
  double _rightStickY = 0;

  StreamSubscription<dynamic>? _inputSub;
  StreamSubscription<dynamic>? _gamepadSub;

  /// Optional callback invoked when a Key Binding Dialog is waiting for the user
  /// to press any physical keyboard key, mouse button, or gamepad button.
  void Function(String label, int hidCode, String source)? onCaptureNextInput;

  IOS27Capabilities get capabilities => _capabilities;
  bool get pointerLocked => _pointerLocked;
  bool get keyboardConnected => _keyboardConnected;
  bool get mouseConnected => _mouseConnected;
  bool get gamepadConnected => _gamepadConnected;
  String get keyboardVendor => _keyboardVendor;
  String get mouseVendor => _mouseVendor;
  String get gamepadVendor => _gamepadVendor;
  Set<String> get pressedKeys => Set.unmodifiable(_pressedKeys);
  Set<String> get pressedMouseButtons => Set.unmodifiable(_pressedMouseButtons);
  Set<String> get pressedGamepadButtons =>
      Set.unmodifiable(_pressedGamepadButtons);
  List<LiveInputEvent> get recentEvents => List.unmodifiable(_recentEvents);

  double get cursorX => _cursorX;
  double get cursorY => _cursorY;
  double get lastMouseDeltaX => _lastMouseDeltaX;
  double get lastMouseDeltaY => _lastMouseDeltaY;
  double get leftStickX => _leftStickX;
  double get leftStickY => _leftStickY;
  double get rightStickX => _rightStickX;
  double get rightStickY => _rightStickY;

  Future<void> initialize() async {
    try {
      final raw = await _inputMethod.invokeMethod<Map<dynamic, dynamic>>('getCapabilities');
      if (raw != null) {
        _capabilities = IOS27Capabilities.fromMap(raw);
        _keyboardConnected = _capabilities.keyboardConnected;
        _mouseConnected = _capabilities.mouseConnected;
        _pointerLocked = _capabilities.pointerLocked;
      }
      await rescanPeripherals();
    } catch (_) {
      // Running in non-iOS or test environment; fallback Flutter listeners remain active.
    }

    _inputSub?.cancel();
    _inputSub = _inputEvents.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) _handleNativeInputEvent(event);
      },
      onError: (_) {},
    );

    _gamepadSub?.cancel();
    _gamepadSub = _gamepadEvents.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) _handleNativeGamepadEvent(event);
      },
      onError: (_) {},
    );

    notifyListeners();
  }

  Future<void> rescanPeripherals() async {
    try {
      final raw = await _inputMethod
          .invokeMethod<Map<dynamic, dynamic>>('rescanPeripherals');
      if (raw != null) {
        final kbs = raw['keyboards'] as List? ?? [];
        final mice = raw['mice'] as List? ?? [];
        _keyboardConnected = kbs.isNotEmpty;
        _mouseConnected = mice.isNotEmpty;
        if (kbs.isNotEmpty && kbs.first is Map) {
          _keyboardVendor = (kbs.first as Map)['vendorName']?.toString() ??
              'Teclado Hardware iOS 27';
        }
        if (mice.isNotEmpty && mice.first is Map) {
          _mouseVendor =
              (mice.first as Map)['vendorName']?.toString() ?? 'Mouse HID iOS 27';
        }
      }

      final controllers =
          await _gamepadMethod.invokeMethod<List<dynamic>>('getConnectedControllers');
      if (controllers != null && controllers.isNotEmpty) {
        _gamepadConnected = true;
        final first = controllers.first as Map;
        _gamepadVendor = first['vendorName']?.toString() ?? 'Controle MFi/HID';
      }
      notifyListeners();
    } catch (_) {
      // Safe fallback outside iOS host
    }
  }

  Future<void> setPointerLock(bool locked) async {
    _pointerLocked = locked;
    try {
      await _inputMethod.invokeMethod('setPointerLock', {'locked': locked});
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setMouseSensitivity(double sensitivity) async {
    try {
      await _inputMethod.invokeMethod(
        'setMouseSensitivity',
        {'sensitivity': sensitivity},
      );
    } catch (_) {}
  }

  Future<void> triggerHaptic({double intensity = 0.8, int durationMs = 120}) async {
    try {
      await _gamepadMethod.invokeMethod('triggerHaptic', {
        'intensity': intensity,
        'durationMs': durationMs,
      });
    } catch (_) {}
  }

  /// Injects Flutter `KeyEvent` (e.g. from `KeyboardListener` or tests) into the same
  /// pipeline used by native iOS 27 `GCKeyboard`.
  void handleFlutterKeyEvent(KeyEvent event) {
    final label = event.logicalKey.keyLabel.isNotEmpty
        ? event.logicalKey.keyLabel.toUpperCase()
        : event.logicalKey.debugName?.toUpperCase() ?? 'KEY';
    final pressed = event is KeyDownEvent || event is KeyRepeatEvent;
    final hid = event.physicalKey.usbHidUsage & 0xFF;

    _keyboardConnected = true;
    if (pressed) {
      _pressedKeys.add(label);
      if (onCaptureNextInput != null) {
        final cb = onCaptureNextInput!;
        onCaptureNextInput = null;
        cb(label, hid, 'keyboard');
      }
    } else {
      _pressedKeys.remove(label);
    }
    _pushEvent(LiveInputEvent(
      source: 'keyboard',
      type: pressed ? 'keyDown' : 'keyUp',
      label: label,
      hidUsage: hid,
      pressed: pressed,
      timestamp: DateTime.now(),
    ));
    notifyListeners();
  }

  /// Injects pointer / mouse movement or click (for hover/desktop/test simulation).
  void handleSyntheticMouseMove(double dx, double dy) {
    _mouseConnected = true;
    _lastMouseDeltaX = dx;
    _lastMouseDeltaY = dy;
    _cursorX = (_cursorX + dx / 800.0).clamp(0.0, 1.0);
    _cursorY = (_cursorY + dy / 450.0).clamp(0.0, 1.0);
    notifyListeners();
  }

  void handleSyntheticMouseButton(String buttonName, bool pressed) {
    _mouseConnected = true;
    final label = 'MOUSE_${buttonName.toUpperCase()}';
    if (pressed) {
      _pressedMouseButtons.add(label);
      if (onCaptureNextInput != null) {
        final cb = onCaptureNextInput!;
        onCaptureNextInput = null;
        cb(label, 0xF0 + _buttonCodeOffset(buttonName), 'mouse');
      }
    } else {
      _pressedMouseButtons.remove(label);
    }
    _pushEvent(LiveInputEvent(
      source: 'mouse',
      type: pressed ? 'mouseDown' : 'mouseUp',
      label: label,
      pressed: pressed,
      timestamp: DateTime.now(),
    ));
    notifyListeners();
  }

  int _buttonCodeOffset(String button) {
    switch (button.toLowerCase()) {
      case 'left':
        return 1;
      case 'right':
        return 2;
      case 'middle':
        return 3;
      case 'side_1':
        return 4;
      case 'side_2':
        return 5;
      default:
        return 0;
    }
  }

  void _handleNativeInputEvent(Map<dynamic, dynamic> event) {
    final type = event['type']?.toString() ?? '';
    switch (type) {
      case 'keyboardConnected':
        _keyboardConnected = true;
        _keyboardVendor = event['vendorName']?.toString() ?? 'Teclado iOS 27';
        break;
      case 'keyboardDisconnected':
        _keyboardConnected = false;
        _pressedKeys.clear();
        break;
      case 'mouseConnected':
        _mouseConnected = true;
        _mouseVendor = event['vendorName']?.toString() ?? 'Mouse iOS 27';
        break;
      case 'mouseDisconnected':
        _mouseConnected = false;
        _pressedMouseButtons.clear();
        break;
      case 'pointerLockChanged':
        _pointerLocked = event['locked'] as bool? ?? false;
        break;
      case 'keyEvent':
        final label = event['keyLabel']?.toString() ?? 'KEY';
        final hid = (event['hidUsage'] as num?)?.toInt() ?? 0;
        final pressed = event['pressed'] as bool? ?? false;
        _keyboardConnected = true;
        if (pressed) {
          _pressedKeys.add(label);
          if (onCaptureNextInput != null) {
            final cb = onCaptureNextInput!;
            onCaptureNextInput = null;
            cb(label, hid, 'keyboard');
          }
        } else {
          _pressedKeys.remove(label);
        }
        _pushEvent(LiveInputEvent(
          source: 'keyboard',
          type: pressed ? 'keyDown' : 'keyUp',
          label: label,
          hidUsage: hid,
          pressed: pressed,
          timestamp: DateTime.now(),
        ));
        break;
      case 'mouseMove':
      case 'pointerHover':
        _mouseConnected = true;
        final dx = (event['deltaX'] as num?)?.toDouble() ?? 0.0;
        final dy = (event['deltaY'] as num?)?.toDouble() ?? 0.0;
        _lastMouseDeltaX = dx;
        _lastMouseDeltaY = dy;
        _cursorX = (_cursorX + dx / 900.0).clamp(0.0, 1.0);
        _cursorY = (_cursorY + dy / 500.0).clamp(0.0, 1.0);
        break;
      case 'mouseButton':
        final btn = event['button']?.toString() ?? 'left';
        final pressed = event['pressed'] as bool? ?? false;
        handleSyntheticMouseButton(btn, pressed);
        return;
      case 'mouseScroll':
        final sy = (event['scrollY'] as num?)?.toDouble() ?? 0.0;
        _pushEvent(LiveInputEvent(
          source: 'mouse',
          type: 'scroll',
          label: sy >= 0 ? 'WHEEL_UP' : 'WHEEL_DOWN',
          deltaY: sy,
          timestamp: DateTime.now(),
        ));
        break;
    }
    notifyListeners();
  }

  void _handleNativeGamepadEvent(Map<dynamic, dynamic> event) {
    final type = event['type']?.toString() ?? '';
    switch (type) {
      case 'controllerConnected':
        _gamepadConnected = true;
        final ctrl = event['controller'] as Map?;
        _gamepadVendor = ctrl?['vendorName']?.toString() ?? 'Controle Conectado';
        break;
      case 'controllerDisconnected':
        _gamepadConnected = false;
        _pressedGamepadButtons.clear();
        break;
      case 'button':
        final name = event['name']?.toString() ?? 'BTN';
        final pressed = event['pressed'] as bool? ?? false;
        _gamepadConnected = true;
        if (pressed) {
          _pressedGamepadButtons.add(name);
          if (onCaptureNextInput != null) {
            final cb = onCaptureNextInput!;
            onCaptureNextInput = null;
            cb(name, 0xD0, 'gamepad');
          }
        } else {
          _pressedGamepadButtons.remove(name);
        }
        _pushEvent(LiveInputEvent(
          source: 'gamepad',
          type: pressed ? 'btnDown' : 'btnUp',
          label: name,
          pressed: pressed,
          timestamp: DateTime.now(),
        ));
        break;
      case 'leftStick':
        _leftStickX = (event['x'] as num?)?.toDouble() ?? 0.0;
        _leftStickY = (event['y'] as num?)?.toDouble() ?? 0.0;
        break;
      case 'rightStick':
        _rightStickX = (event['x'] as num?)?.toDouble() ?? 0.0;
        _rightStickY = (event['y'] as num?)?.toDouble() ?? 0.0;
        break;
    }
    notifyListeners();
  }

  void _pushEvent(LiveInputEvent ev) {
    _recentEvents.insert(0, ev);
    if (_recentEvents.length > 40) {
      _recentEvents.removeLast();
    }
  }

  @override
  void dispose() {
    _inputSub?.cancel();
    _gamepadSub?.cancel();
    super.dispose();
  }
}
