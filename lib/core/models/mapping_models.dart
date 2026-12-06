import 'dart:convert';
import 'package:flutter/foundation.dart';

enum KeyNodeType {
  normal,
  rockerWasd,
  mouseAimView,
  fireClick,
  smartGunTrigger,
  macro,
  combo,
  cursorToggle,
  rapidFire,
  slide,
  swipe,
  directionSkill,
  touchpad,
}

enum MacroStartMode {
  once,
  holdLoop,
  toggleLoop,
}

enum SocdMode {
  neutral,
  upPriority,
  lastInputPriority,
}

enum MouseCursorStyle {
  classicArrow,
  tacticalCrosshair,
  neonDot,
  hiddenWhenLocked,
}

@immutable
class KeyNode {
  final String id;
  final String label;
  final int hidUsageCode;
  final double x; // Normalized 0.0..1.0 on game viewport
  final double y; // Normalized 0.0..1.0 on game viewport
  final double radius;
  final KeyNodeType type;
  final int turboFrequencyHz;
  final double sensitivityX;
  final double sensitivityY;
  final bool hipFirePause;
  final bool toggleCursorOnClick;
  final String? linkedMacroId;
  final List<String> comboKeys;

  const KeyNode({
    required this.id,
    required this.label,
    required this.hidUsageCode,
    required this.x,
    required this.y,
    this.radius = 28.0,
    this.type = KeyNodeType.normal,
    this.turboFrequencyHz = 10,
    this.sensitivityX = 1.0,
    this.sensitivityY = 1.0,
    this.hipFirePause = false,
    this.toggleCursorOnClick = false,
    this.linkedMacroId,
    this.comboKeys = const [],
  });

  KeyNode copyWith({
    String? label,
    int? hidUsageCode,
    double? x,
    double? y,
    double? radius,
    KeyNodeType? type,
    int? turboFrequencyHz,
    double? sensitivityX,
    double? sensitivityY,
    bool? hipFirePause,
    bool? toggleCursorOnClick,
    String? linkedMacroId,
    List<String>? comboKeys,
  }) {
    return KeyNode(
      id: id,
      label: label ?? this.label,
      hidUsageCode: hidUsageCode ?? this.hidUsageCode,
      x: x ?? this.x,
      y: y ?? this.y,
      radius: radius ?? this.radius,
      type: type ?? this.type,
      turboFrequencyHz: turboFrequencyHz ?? this.turboFrequencyHz,
      sensitivityX: sensitivityX ?? this.sensitivityX,
      sensitivityY: sensitivityY ?? this.sensitivityY,
      hipFirePause: hipFirePause ?? this.hipFirePause,
      toggleCursorOnClick: toggleCursorOnClick ?? this.toggleCursorOnClick,
      linkedMacroId: linkedMacroId ?? this.linkedMacroId,
      comboKeys: comboKeys ?? this.comboKeys,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'hidUsageCode': hidUsageCode,
        'x': x,
        'y': y,
        'radius': radius,
        'type': type.name,
        'turboFrequencyHz': turboFrequencyHz,
        'sensitivityX': sensitivityX,
        'sensitivityY': sensitivityY,
        'hipFirePause': hipFirePause,
        'toggleCursorOnClick': toggleCursorOnClick,
        'linkedMacroId': linkedMacroId,
        'comboKeys': comboKeys,
      };

  factory KeyNode.fromJson(Map<String, dynamic> json) => KeyNode(
        id: json['id'] as String,
        label: json['label'] as String,
        hidUsageCode: (json['hidUsageCode'] as num?)?.toInt() ?? 0,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        radius: (json['radius'] as num?)?.toDouble() ?? 28.0,
        type: KeyNodeType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => KeyNodeType.normal,
        ),
        turboFrequencyHz: (json['turboFrequencyHz'] as num?)?.toInt() ?? 10,
        sensitivityX: (json['sensitivityX'] as num?)?.toDouble() ?? 1.0,
        sensitivityY: (json['sensitivityY'] as num?)?.toDouble() ?? 1.0,
        hipFirePause: json['hipFirePause'] as bool? ?? false,
        toggleCursorOnClick: json['toggleCursorOnClick'] as bool? ?? false,
        linkedMacroId: json['linkedMacroId'] as String?,
        comboKeys: (json['comboKeys'] as List?)?.cast<String>() ?? const [],
      );
}

@immutable
class MacroStep {
  final String actionType; // 'tap' | 'hold' | 'swipe' | 'delay' | 'key'
  final double x;
  final double y;
  final double? endX;
  final double? endY;
  final int delayBeforeMs;
  final int durationMs;
  final String? keyLabel;

  const MacroStep({
    required this.actionType,
    this.x = 0.5,
    this.y = 0.5,
    this.endX,
    this.endY,
    this.delayBeforeMs = 40,
    this.durationMs = 60,
    this.keyLabel,
  });

  Map<String, dynamic> toJson() => {
        'actionType': actionType,
        'x': x,
        'y': y,
        'endX': endX,
        'endY': endY,
        'delayBeforeMs': delayBeforeMs,
        'durationMs': durationMs,
        'keyLabel': keyLabel,
      };

  factory MacroStep.fromJson(Map<String, dynamic> json) => MacroStep(
        actionType: json['actionType'] as String? ?? 'tap',
        x: (json['x'] as num?)?.toDouble() ?? 0.5,
        y: (json['y'] as num?)?.toDouble() ?? 0.5,
        endX: (json['endX'] as num?)?.toDouble(),
        endY: (json['endY'] as num?)?.toDouble(),
        delayBeforeMs: (json['delayBeforeMs'] as num?)?.toInt() ?? 40,
        durationMs: (json['durationMs'] as num?)?.toInt() ?? 60,
        keyLabel: json['keyLabel'] as String?,
      );
}

@immutable
class MacroConfig {
  final String id;
  final String name;
  final String triggerKeyLabel;
  final int triggerHidCode;
  final MacroStartMode startMode;
  final List<MacroStep> steps;
  final bool isCloudMacro;

  const MacroConfig({
    required this.id,
    required this.name,
    required this.triggerKeyLabel,
    required this.triggerHidCode,
    this.startMode = MacroStartMode.once,
    this.steps = const [],
    this.isCloudMacro = false,
  });

  MacroConfig copyWith({
    String? name,
    String? triggerKeyLabel,
    int? triggerHidCode,
    MacroStartMode? startMode,
    List<MacroStep>? steps,
  }) {
    return MacroConfig(
      id: id,
      name: name ?? this.name,
      triggerKeyLabel: triggerKeyLabel ?? this.triggerKeyLabel,
      triggerHidCode: triggerHidCode ?? this.triggerHidCode,
      startMode: startMode ?? this.startMode,
      steps: steps ?? this.steps,
      isCloudMacro: isCloudMacro,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'triggerKeyLabel': triggerKeyLabel,
        'triggerHidCode': triggerHidCode,
        'startMode': startMode.name,
        'steps': steps.map((s) => s.toJson()).toList(),
        'isCloudMacro': isCloudMacro,
      };

  factory MacroConfig.fromJson(Map<String, dynamic> json) => MacroConfig(
        id: json['id'] as String,
        name: json['name'] as String,
        triggerKeyLabel: json['triggerKeyLabel'] as String? ?? 'G',
        triggerHidCode: (json['triggerHidCode'] as num?)?.toInt() ?? 0x0A,
        startMode: MacroStartMode.values.firstWhere(
          (e) => e.name == json['startMode'],
          orElse: () => MacroStartMode.once,
        ),
        steps: (json['steps'] as List? ?? [])
            .map((e) => MacroStep.fromJson(e as Map<String, dynamic>))
            .toList(),
        isCloudMacro: json['isCloudMacro'] as bool? ?? false,
      );
}

@immutable
class ComboKeyBinding {
  final String id;
  final String firstKey;
  final String secondKey;
  final String targetLabel;
  final int intervalMs;

  const ComboKeyBinding({
    required this.id,
    required this.firstKey,
    required this.secondKey,
    required this.targetLabel,
    this.intervalMs = 30,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstKey': firstKey,
        'secondKey': secondKey,
        'targetLabel': targetLabel,
        'intervalMs': intervalMs,
      };

  factory ComboKeyBinding.fromJson(Map<String, dynamic> json) => ComboKeyBinding(
        id: json['id'] as String,
        firstKey: json['firstKey'] as String,
        secondKey: json['secondKey'] as String,
        targetLabel: json['targetLabel'] as String,
        intervalMs: (json['intervalMs'] as num?)?.toInt() ?? 30,
      );
}

@immutable
class PressGunWeaponProfile {
  final String id;
  final String weaponName;
  final String switchKey;
  final int standingRecoil;
  final int crouchRecoil;
  final int proneRecoil;
  final int scope2xRecoil;
  final int scope4xRecoil;
  final int horizontalDrift;
  final int fireIntervalMs;

  const PressGunWeaponProfile({
    required this.id,
    required this.weaponName,
    required this.switchKey,
    this.standingRecoil = 28,
    this.crouchRecoil = 20,
    this.proneRecoil = 14,
    this.scope2xRecoil = 34,
    this.scope4xRecoil = 48,
    this.horizontalDrift = 0,
    this.fireIntervalMs = 85,
  });

  PressGunWeaponProfile copyWith({
    String? weaponName,
    String? switchKey,
    int? standingRecoil,
    int? crouchRecoil,
    int? proneRecoil,
    int? scope2xRecoil,
    int? scope4xRecoil,
    int? horizontalDrift,
    int? fireIntervalMs,
  }) {
    return PressGunWeaponProfile(
      id: id,
      weaponName: weaponName ?? this.weaponName,
      switchKey: switchKey ?? this.switchKey,
      standingRecoil: standingRecoil ?? this.standingRecoil,
      crouchRecoil: crouchRecoil ?? this.crouchRecoil,
      proneRecoil: proneRecoil ?? this.proneRecoil,
      scope2xRecoil: scope2xRecoil ?? this.scope2xRecoil,
      scope4xRecoil: scope4xRecoil ?? this.scope4xRecoil,
      horizontalDrift: horizontalDrift ?? this.horizontalDrift,
      fireIntervalMs: fireIntervalMs ?? this.fireIntervalMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'weaponName': weaponName,
        'switchKey': switchKey,
        'standingRecoil': standingRecoil,
        'crouchRecoil': crouchRecoil,
        'proneRecoil': proneRecoil,
        'scope2xRecoil': scope2xRecoil,
        'scope4xRecoil': scope4xRecoil,
        'horizontalDrift': horizontalDrift,
        'fireIntervalMs': fireIntervalMs,
      };

  factory PressGunWeaponProfile.fromJson(Map<String, dynamic> json) =>
      PressGunWeaponProfile(
        id: json['id'] as String,
        weaponName: json['weaponName'] as String,
        switchKey: json['switchKey'] as String? ?? '1',
        standingRecoil: (json['standingRecoil'] as num?)?.toInt() ?? 28,
        crouchRecoil: (json['crouchRecoil'] as num?)?.toInt() ?? 20,
        proneRecoil: (json['proneRecoil'] as num?)?.toInt() ?? 14,
        scope2xRecoil: (json['scope2xRecoil'] as num?)?.toInt() ?? 34,
        scope4xRecoil: (json['scope4xRecoil'] as num?)?.toInt() ?? 48,
        horizontalDrift: (json['horizontalDrift'] as num?)?.toInt() ?? 0,
        fireIntervalMs: (json['fireIntervalMs'] as num?)?.toInt() ?? 85,
      );
}

@immutable
class PressGunConfig {
  final bool enabled;
  final bool dynamicRecoilCompensation;
  final bool onlyWhenAiming;
  final String fireKey;
  final String aimKey;
  final String crouchKey;
  final String proneKey;
  final int activeWeaponIndex;
  final List<PressGunWeaponProfile> weapons;

  const PressGunConfig({
    this.enabled = false,
    this.dynamicRecoilCompensation = true,
    this.onlyWhenAiming = false,
    this.fireKey = 'MOUSE_LEFT',
    this.aimKey = 'MOUSE_RIGHT',
    this.crouchKey = 'C',
    this.proneKey = 'Z',
    this.activeWeaponIndex = 0,
    this.weapons = const [
      PressGunWeaponProfile(
        id: 'w1',
        weaponName: 'M416 / Assault Rifle',
        switchKey: '1',
        standingRecoil: 26,
        crouchRecoil: 18,
        proneRecoil: 11,
        scope2xRecoil: 34,
        scope4xRecoil: 48,
      ),
      PressGunWeaponProfile(
        id: 'w2',
        weaponName: 'AKM / Heavy AR',
        switchKey: '2',
        standingRecoil: 38,
        crouchRecoil: 28,
        proneRecoil: 18,
        scope2xRecoil: 46,
        scope4xRecoil: 62,
      ),
    ],
  });

  PressGunConfig copyWith({
    bool? enabled,
    bool? dynamicRecoilCompensation,
    bool? onlyWhenAiming,
    int? activeWeaponIndex,
    List<PressGunWeaponProfile>? weapons,
  }) {
    return PressGunConfig(
      enabled: enabled ?? this.enabled,
      dynamicRecoilCompensation:
          dynamicRecoilCompensation ?? this.dynamicRecoilCompensation,
      onlyWhenAiming: onlyWhenAiming ?? this.onlyWhenAiming,
      fireKey: fireKey,
      aimKey: aimKey,
      crouchKey: crouchKey,
      proneKey: proneKey,
      activeWeaponIndex: activeWeaponIndex ?? this.activeWeaponIndex,
      weapons: weapons ?? this.weapons,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'dynamicRecoilCompensation': dynamicRecoilCompensation,
        'onlyWhenAiming': onlyWhenAiming,
        'fireKey': fireKey,
        'aimKey': aimKey,
        'crouchKey': crouchKey,
        'proneKey': proneKey,
        'activeWeaponIndex': activeWeaponIndex,
        'weapons': weapons.map((w) => w.toJson()).toList(),
      };

  factory PressGunConfig.fromJson(Map<String, dynamic> json) => PressGunConfig(
        enabled: json['enabled'] as bool? ?? false,
        dynamicRecoilCompensation:
            json['dynamicRecoilCompensation'] as bool? ?? true,
        onlyWhenAiming: json['onlyWhenAiming'] as bool? ?? false,
        fireKey: json['fireKey'] as String? ?? 'MOUSE_LEFT',
        aimKey: json['aimKey'] as String? ?? 'MOUSE_RIGHT',
        crouchKey: json['crouchKey'] as String? ?? 'C',
        proneKey: json['proneKey'] as String? ?? 'Z',
        activeWeaponIndex: (json['activeWeaponIndex'] as num?)?.toInt() ?? 0,
        weapons: (json['weapons'] as List? ?? [])
            .map((e) => PressGunWeaponProfile.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

@immutable
class RockerCurveConfig {
  final int innerDeadzone;
  final int outerDeadzone;
  final double curvePoint1X;
  final double curvePoint1Y;
  final double curvePoint2X;
  final double curvePoint2Y;
  final double sensitivityX;
  final double sensitivityY;
  final bool lockXY;
  final bool invertY;

  const RockerCurveConfig({
    this.innerDeadzone = 5,
    this.outerDeadzone = 98,
    this.curvePoint1X = 0.25,
    this.curvePoint1Y = 0.20,
    this.curvePoint2X = 0.75,
    this.curvePoint2Y = 0.85,
    this.sensitivityX = 1.0,
    this.sensitivityY = 1.0,
    this.lockXY = true,
    this.invertY = false,
  });

  RockerCurveConfig copyWith({
    int? innerDeadzone,
    int? outerDeadzone,
    double? curvePoint1X,
    double? curvePoint1Y,
    double? curvePoint2X,
    double? curvePoint2Y,
    double? sensitivityX,
    double? sensitivityY,
    bool? lockXY,
    bool? invertY,
  }) {
    return RockerCurveConfig(
      innerDeadzone: innerDeadzone ?? this.innerDeadzone,
      outerDeadzone: outerDeadzone ?? this.outerDeadzone,
      curvePoint1X: curvePoint1X ?? this.curvePoint1X,
      curvePoint1Y: curvePoint1Y ?? this.curvePoint1Y,
      curvePoint2X: curvePoint2X ?? this.curvePoint2X,
      curvePoint2Y: curvePoint2Y ?? this.curvePoint2Y,
      sensitivityX: sensitivityX ?? this.sensitivityX,
      sensitivityY: sensitivityY ?? this.sensitivityY,
      lockXY: lockXY ?? this.lockXY,
      invertY: invertY ?? this.invertY,
    );
  }
}

@immutable
class TriggerConfig {
  final int leftStartDeadzone;
  final int leftEndLimit;
  final bool leftHairTrigger;
  final int rightStartDeadzone;
  final int rightEndLimit;
  final bool rightHairTrigger;

  const TriggerConfig({
    this.leftStartDeadzone = 4,
    this.leftEndLimit = 95,
    this.leftHairTrigger = false,
    this.rightStartDeadzone = 4,
    this.rightEndLimit = 95,
    this.rightHairTrigger = false,
  });

  TriggerConfig copyWith({
    int? leftStartDeadzone,
    int? leftEndLimit,
    bool? leftHairTrigger,
    int? rightStartDeadzone,
    int? rightEndLimit,
    bool? rightHairTrigger,
  }) {
    return TriggerConfig(
      leftStartDeadzone: leftStartDeadzone ?? this.leftStartDeadzone,
      leftEndLimit: leftEndLimit ?? this.leftEndLimit,
      leftHairTrigger: leftHairTrigger ?? this.leftHairTrigger,
      rightStartDeadzone: rightStartDeadzone ?? this.rightStartDeadzone,
      rightEndLimit: rightEndLimit ?? this.rightEndLimit,
      rightHairTrigger: rightHairTrigger ?? this.rightHairTrigger,
    );
  }
}

@immutable
class VibrationConfig {
  final bool enabled;
  final int leftMotorIntensity; // 0..100
  final int rightMotorIntensity; // 0..100
  final bool continuousVibration;
  final List<String> keyTriggerButtons;

  const VibrationConfig({
    this.enabled = true,
    this.leftMotorIntensity = 70,
    this.rightMotorIntensity = 70,
    this.continuousVibration = false,
    this.keyTriggerButtons = const ['R2', 'L2'],
  });

  VibrationConfig copyWith({
    bool? enabled,
    int? leftMotorIntensity,
    int? rightMotorIntensity,
    bool? continuousVibration,
    List<String>? keyTriggerButtons,
  }) {
    return VibrationConfig(
      enabled: enabled ?? this.enabled,
      leftMotorIntensity: leftMotorIntensity ?? this.leftMotorIntensity,
      rightMotorIntensity: rightMotorIntensity ?? this.rightMotorIntensity,
      continuousVibration: continuousVibration ?? this.continuousVibration,
      keyTriggerButtons: keyTriggerButtons ?? this.keyTriggerButtons,
    );
  }
}

@immutable
class GyroMotionConfig {
  final bool enabled;
  final double sensitivityX;
  final double sensitivityY;
  final int deadzone;
  final bool invertX;
  final bool invertY;
  final String activationButton;
  final String outputMode; // 'rightStick' | 'mouse'
  final bool driftCalibrated;

  const GyroMotionConfig({
    this.enabled = false,
    this.sensitivityX = 1.2,
    this.sensitivityY = 1.2,
    this.deadzone = 3,
    this.invertX = false,
    this.invertY = false,
    this.activationButton = 'L2',
    this.outputMode = 'rightStick',
    this.driftCalibrated = true,
  });

  GyroMotionConfig copyWith({
    bool? enabled,
    double? sensitivityX,
    double? sensitivityY,
    int? deadzone,
    bool? invertX,
    bool? invertY,
    String? activationButton,
    String? outputMode,
    bool? driftCalibrated,
  }) {
    return GyroMotionConfig(
      enabled: enabled ?? this.enabled,
      sensitivityX: sensitivityX ?? this.sensitivityX,
      sensitivityY: sensitivityY ?? this.sensitivityY,
      deadzone: deadzone ?? this.deadzone,
      invertX: invertX ?? this.invertX,
      invertY: invertY ?? this.invertY,
      activationButton: activationButton ?? this.activationButton,
      outputMode: outputMode ?? this.outputMode,
      driftCalibrated: driftCalibrated ?? this.driftCalibrated,
    );
  }
}

@immutable
class TouchpadConfig {
  final bool enabled;
  final String layoutAsset;
  final double sensitivityX;
  final double sensitivityY;
  final bool tapToClick;
  final String mode; // 'mouse' | 'stick' | 'splitButtons'

  const TouchpadConfig({
    this.enabled = true,
    this.layoutAsset = 'assets/images/touchpad_svg/ZJ-GP05_PS.svg',
    this.sensitivityX = 1.4,
    this.sensitivityY = 1.4,
    this.tapToClick = true,
    this.mode = 'mouse',
  });

  TouchpadConfig copyWith({
    bool? enabled,
    String? layoutAsset,
    double? sensitivityX,
    double? sensitivityY,
    bool? tapToClick,
    String? mode,
  }) {
    return TouchpadConfig(
      enabled: enabled ?? this.enabled,
      layoutAsset: layoutAsset ?? this.layoutAsset,
      sensitivityX: sensitivityX ?? this.sensitivityX,
      sensitivityY: sensitivityY ?? this.sensitivityY,
      tapToClick: tapToClick ?? this.tapToClick,
      mode: mode ?? this.mode,
    );
  }
}

@immutable
class HitboxConfig {
  final SocdMode socdMode;
  final bool tournamentLockEnabled;
  final List<String> lockedSystemButtons;
  final String oledFontName;
  final int debounceMs;

  const HitboxConfig({
    this.socdMode = SocdMode.neutral,
    this.tournamentLockEnabled = false,
    this.lockedSystemButtons = const ['HOME', 'SELECT', 'TURBO'],
    this.oledFontName = 'OPPOSans20-ExtraLight.ttf',
    this.debounceMs = 2,
  });

  HitboxConfig copyWith({
    SocdMode? socdMode,
    bool? tournamentLockEnabled,
    List<String>? lockedSystemButtons,
    String? oledFontName,
    int? debounceMs,
  }) {
    return HitboxConfig(
      socdMode: socdMode ?? this.socdMode,
      tournamentLockEnabled:
          tournamentLockEnabled ?? this.tournamentLockEnabled,
      lockedSystemButtons: lockedSystemButtons ?? this.lockedSystemButtons,
      oledFontName: oledFontName ?? this.oledFontName,
      debounceMs: debounceMs ?? this.debounceMs,
    );
  }
}

@immutable
class KeyboardMouseParamConfig {
  final int mouseDpi;
  final int pollingRateHz;
  final double mouseSensitivityX;
  final double mouseSensitivityY;
  final double adsSensitivityX;
  final double adsSensitivityY;
  final bool lockXY;
  final bool ios27RawMouseDelta;
  final bool pointerLockInGame;
  final String cursorToggleKey;
  final MouseCursorStyle cursorStyle;
  final bool flexibleGunEnabled;
  final double flexibleGunBoost;

  const KeyboardMouseParamConfig({
    this.mouseDpi = 1600,
    this.pollingRateHz = 500,
    this.mouseSensitivityX = 1.6,
    this.mouseSensitivityY = 1.6,
    this.adsSensitivityX = 1.1,
    this.adsSensitivityY = 1.1,
    this.lockXY = true,
    this.ios27RawMouseDelta = true,
    this.pointerLockInGame = true,
    this.cursorToggleKey = 'MOUSE_MIDDLE',
    this.cursorStyle = MouseCursorStyle.tacticalCrosshair,
    this.flexibleGunEnabled = false,
    this.flexibleGunBoost = 1.35,
  });

  KeyboardMouseParamConfig copyWith({
    int? mouseDpi,
    int? pollingRateHz,
    double? mouseSensitivityX,
    double? mouseSensitivityY,
    double? adsSensitivityX,
    double? adsSensitivityY,
    bool? lockXY,
    bool? ios27RawMouseDelta,
    bool? pointerLockInGame,
    String? cursorToggleKey,
    MouseCursorStyle? cursorStyle,
    bool? flexibleGunEnabled,
    double? flexibleGunBoost,
  }) {
    return KeyboardMouseParamConfig(
      mouseDpi: mouseDpi ?? this.mouseDpi,
      pollingRateHz: pollingRateHz ?? this.pollingRateHz,
      mouseSensitivityX: mouseSensitivityX ?? this.mouseSensitivityX,
      mouseSensitivityY: mouseSensitivityY ?? this.mouseSensitivityY,
      adsSensitivityX: adsSensitivityX ?? this.adsSensitivityX,
      adsSensitivityY: adsSensitivityY ?? this.adsSensitivityY,
      lockXY: lockXY ?? this.lockXY,
      ios27RawMouseDelta: ios27RawMouseDelta ?? this.ios27RawMouseDelta,
      pointerLockInGame: pointerLockInGame ?? this.pointerLockInGame,
      cursorToggleKey: cursorToggleKey ?? this.cursorToggleKey,
      cursorStyle: cursorStyle ?? this.cursorStyle,
      flexibleGunEnabled: flexibleGunEnabled ?? this.flexibleGunEnabled,
      flexibleGunBoost: flexibleGunBoost ?? this.flexibleGunBoost,
    );
  }
}

@immutable
class GameKeyConfig {
  final String id;
  final String gameId;
  final String name;
  final String targetDeviceModel;
  final String modeTag; // 'throne' | 'direct' | 'gamepad' | 'touchpad' | 'hitbox'
  final List<KeyNode> keyNodes;
  final List<MacroConfig> macros;
  final List<ComboKeyBinding> comboKeys;
  final PressGunConfig pressGun;
  final String? backgroundImagePath;
  final String shareCode;
  final DateTime updatedAt;

  const GameKeyConfig({
    required this.id,
    required this.gameId,
    required this.name,
    required this.targetDeviceModel,
    required this.modeTag,
    required this.keyNodes,
    this.macros = const [],
    this.comboKeys = const [],
    this.pressGun = const PressGunConfig(),
    this.backgroundImagePath,
    required this.shareCode,
    required this.updatedAt,
  });

  GameKeyConfig copyWith({
    String? name,
    String? targetDeviceModel,
    List<KeyNode>? keyNodes,
    List<MacroConfig>? macros,
    List<ComboKeyBinding>? comboKeys,
    PressGunConfig? pressGun,
    String? backgroundImagePath,
    DateTime? updatedAt,
  }) {
    return GameKeyConfig(
      id: id,
      gameId: gameId,
      name: name ?? this.name,
      targetDeviceModel: targetDeviceModel ?? this.targetDeviceModel,
      modeTag: modeTag,
      keyNodes: keyNodes ?? this.keyNodes,
      macros: macros ?? this.macros,
      comboKeys: comboKeys ?? this.comboKeys,
      pressGun: pressGun ?? this.pressGun,
      backgroundImagePath: backgroundImagePath ?? this.backgroundImagePath,
      shareCode: shareCode,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  String encodeSharePayload() {
    final map = {
      'v': 2,
      'name': name,
      'gameId': gameId,
      'device': targetDeviceModel,
      'mode': modeTag,
      'nodes': keyNodes.map((n) => n.toJson()).toList(),
      'macros': macros.map((m) => m.toJson()).toList(),
      'combos': comboKeys.map((c) => c.toJson()).toList(),
      'pressGun': pressGun.toJson(),
    };
    return base64Url.encode(utf8.encode(jsonEncode(map)));
  }

  static GameKeyConfig? tryDecodeSharePayload(String payload, String newId) {
    try {
      final raw = utf8.decode(base64Url.decode(payload.trim()));
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return GameKeyConfig(
        id: newId,
        gameId: map['gameId'] as String? ?? 'custom',
        name: map['name'] as String? ?? 'Config Importada',
        targetDeviceModel: map['device'] as String? ?? 'PG-9116',
        modeTag: map['mode'] as String? ?? 'throne',
        keyNodes: (map['nodes'] as List? ?? [])
            .map((e) => KeyNode.fromJson(e as Map<String, dynamic>))
            .toList(),
        macros: (map['macros'] as List? ?? [])
            .map((e) => MacroConfig.fromJson(e as Map<String, dynamic>))
            .toList(),
        comboKeys: (map['combos'] as List? ?? [])
            .map((e) => ComboKeyBinding.fromJson(e as Map<String, dynamic>))
            .toList(),
        pressGun: map['pressGun'] is Map<String, dynamic>
            ? PressGunConfig.fromJson(map['pressGun'] as Map<String, dynamic>)
            : const PressGunConfig(),
        shareCode: 'GG-IMP-${newId.substring(0, 4).toUpperCase()}',
        updatedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}

@immutable
class GameInfo {
  final String id;
  final String title;
  final String category;
  final String bundleScheme;
  final bool supportsKbm;
  final bool supportsGamepad;
  final bool supportsHitbox;

  const GameInfo({
    required this.id,
    required this.title,
    required this.category,
    required this.bundleScheme,
    this.supportsKbm = true,
    this.supportsGamepad = true,
    this.supportsHitbox = false,
  });
}

@immutable
class OtaFirmwareInfo {
  final String version;
  final String modelCode;
  final bool isBeta;
  final String changelogPt;
  final String downloadUrl;
  final String sha256;
  final int sizeBytes;

  const OtaFirmwareInfo({
    required this.version,
    required this.modelCode,
    this.isBeta = false,
    required this.changelogPt,
    required this.downloadUrl,
    required this.sha256,
    required this.sizeBytes,
  });
}
