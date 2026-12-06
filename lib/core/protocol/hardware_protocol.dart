import 'dart:typed_data';
import '../models/device_models.dart';
import '../models/mapping_models.dart';

/// Binary BLE packet encoder/decoder for:
/// 1. Geekgamer / Zikway BLE protocol (`AE40` / `AE41` / `AE42`)
/// 2. iPega PG-9116 BLE protocol (`FFF0` / `FFE0` / Direct Play / Throne KBM)
/// 3. HY_HITBOX protocol (`HitboxProtocol`)
class HardwareProtocolEncoder {
  static const int zikwayHeader0 = 0xA5;
  static const int zikwayHeader1 = 0x5A;

  static const int ipegaHeader0 = 0xAB;
  static const int ipegaHeader1 = 0x91;

  // Command opcodes
  static const int cmdQueryDeviceInfo = 0x01;
  static const int cmdSetOperatingMode = 0x02;
  static const int cmdUploadKeyMapping = 0x10;
  static const int cmdUploadMacro = 0x12;
  static const int cmdUploadPressGun = 0x14;
  static const int cmdUploadMouseParams = 0x16;
  static const int cmdUploadRockerCurve = 0x20;
  static const int cmdUploadTrigger = 0x21;
  static const int cmdUploadVibration = 0x22;
  static const int cmdUploadGyro = 0x23;
  static const int cmdUploadTouchpad = 0x24;
  static const int cmdUploadHitbox = 0x30;
  static const int cmdSwitchOnboardSlot = 0x40;
  static const int cmdSetSleepAndLed = 0x41;
  static const int cmdFactoryReset = 0xFE;

  /// Compute 8-bit XOR checksum over payload bytes.
  static int computeChecksum(List<int> bytes) {
    var acc = 0;
    for (final b in bytes) {
      acc ^= (b & 0xFF);
    }
    return acc & 0xFF;
  }

  /// Wrap command + payload into either a Zikway or iPega PG-9116 BLE frame,
  /// chunked safely into MTU-friendly packets (20 bytes default / 180 bytes negotiated).
  static List<Uint8List> frameCommand({
    required String protocolFamily,
    required int command,
    required List<int> payload,
    int mtuPayloadLimit = 20,
  }) {
    final isIpega = protocolFamily == 'ipega_9116';
    final h0 = isIpega ? ipegaHeader0 : zikwayHeader0;
    final h1 = isIpega ? ipegaHeader1 : zikwayHeader1;

    final body = <int>[
      command & 0xFF,
      (payload.length >> 8) & 0xFF,
      payload.length & 0xFF,
      ...payload,
    ];
    final checksum = computeChecksum(body);
    final fullFrame = Uint8List.fromList([h0, h1, ...body, checksum]);

    if (fullFrame.length <= mtuPayloadLimit) {
      return [fullFrame];
    }

    final chunks = <Uint8List>[];
    for (var offset = 0; offset < fullFrame.length; offset += mtuPayloadLimit) {
      final end = (offset + mtuPayloadLimit).clamp(0, fullFrame.length);
      chunks.add(Uint8List.sublistView(fullFrame, offset, end));
    }
    return chunks;
  }

  /// Encode complete key mapping configuration (Throne / Direct Play / iPega PG-9116).
  static List<Uint8List> encodeKeyConfig({
    required ConnectedDeviceState device,
    required GameKeyConfig config,
    required double screenWidth,
    required double screenHeight,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    final payload = <int>[
      device.activeOnboardSlot & 0xFF,
      config.keyNodes.length & 0xFF,
      ((screenWidth.toInt()) >> 8) & 0xFF,
      screenWidth.toInt() & 0xFF,
      ((screenHeight.toInt()) >> 8) & 0xFF,
      screenHeight.toInt() & 0xFF,
    ];

    for (final node in config.keyNodes) {
      final px = (node.x.clamp(0.0, 1.0) * 4095).round();
      final py = (node.y.clamp(0.0, 1.0) * 4095).round();
      payload.addAll([
        node.hidUsageCode & 0xFF,
        node.type.index & 0xFF,
        (px >> 8) & 0xFF,
        px & 0xFF,
        (py >> 8) & 0xFF,
        py & 0xFF,
        node.radius.round().clamp(8, 120) & 0xFF,
        node.turboFrequencyHz.clamp(1, 50) & 0xFF,
        (node.sensitivityX * 10).round().clamp(1, 255) & 0xFF,
        (node.sensitivityY * 10).round().clamp(1, 255) & 0xFF,
        ((node.hipFirePause ? 1 : 0) | (node.toggleCursorOnClick ? 2 : 0)),
      ]);
    }

    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadKeyMapping,
      payload: payload,
    );
  }

  /// Encode iOS 27 keyboard & mouse parameters (DPI, polling rate, X/Y & ADS sensitivity,
  /// raw delta mode, pointer lock, and flexible gun boost) for PG-9116 / ZJ-MB05/MB07.
  static List<Uint8List> encodeKeyboardMouseParams({
    required ConnectedDeviceState device,
    required KeyboardMouseParamConfig params,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    final payload = <int>[
      (params.mouseDpi >> 8) & 0xFF,
      params.mouseDpi & 0xFF,
      (params.pollingRateHz >> 8) & 0xFF,
      params.pollingRateHz & 0xFF,
      (params.mouseSensitivityX * 20).round().clamp(1, 255),
      (params.mouseSensitivityY * 20).round().clamp(1, 255),
      (params.adsSensitivityX * 20).round().clamp(1, 255),
      (params.adsSensitivityY * 20).round().clamp(1, 255),
      (params.ios27RawMouseDelta ? 1 : 0) |
          (params.pointerLockInGame ? 2 : 0) |
          (params.flexibleGunEnabled ? 4 : 0),
      (params.flexibleGunBoost * 20).round().clamp(10, 255),
    ];
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadMouseParams,
      payload: payload,
    );
  }

  /// Encode Smart Recoil / Press Gun configuration.
  static List<Uint8List> encodePressGun({
    required ConnectedDeviceState device,
    required PressGunConfig pressGun,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    final activeWeapon = pressGun.weapons.isNotEmpty
        ? pressGun.weapons[
            pressGun.activeWeaponIndex.clamp(0, pressGun.weapons.length - 1)]
        : const PressGunWeaponProfile(
            id: 'default', weaponName: 'Default', switchKey: '1');

    final payload = <int>[
      pressGun.enabled ? 1 : 0,
      pressGun.dynamicRecoilCompensation ? 1 : 0,
      pressGun.onlyWhenAiming ? 1 : 0,
      activeWeapon.standingRecoil.clamp(0, 100),
      activeWeapon.crouchRecoil.clamp(0, 100),
      activeWeapon.proneRecoil.clamp(0, 100),
      activeWeapon.scope2xRecoil.clamp(0, 100),
      activeWeapon.scope4xRecoil.clamp(0, 100),
      (activeWeapon.horizontalDrift + 50).clamp(0, 100),
      activeWeapon.fireIntervalMs.clamp(20, 255),
    ];
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadPressGun,
      payload: payload,
    );
  }

  /// Encode Macro sequence (up to 16 macros supported per device).
  static List<Uint8List> encodeMacro({
    required ConnectedDeviceState device,
    required MacroConfig macro,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    final payload = <int>[
      macro.triggerHidCode & 0xFF,
      macro.startMode.index & 0xFF,
      macro.steps.length.clamp(0, 32) & 0xFF,
    ];
    for (final step in macro.steps.take(32)) {
      final px = (step.x.clamp(0.0, 1.0) * 4095).round();
      final py = (step.y.clamp(0.0, 1.0) * 4095).round();
      payload.addAll([
        (px >> 8) & 0xFF,
        px & 0xFF,
        (py >> 8) & 0xFF,
        py & 0xFF,
        (step.delayBeforeMs >> 8) & 0xFF,
        step.delayBeforeMs & 0xFF,
        (step.durationMs >> 8) & 0xFF,
        step.durationMs & 0xFF,
      ]);
    }
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadMacro,
      payload: payload,
    );
  }

  /// Encode Rocker deadzone & Bezier response curve.
  static List<Uint8List> encodeRockerCurve({
    required ConnectedDeviceState device,
    required bool isLeftStick,
    required RockerCurveConfig curve,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    final payload = <int>[
      isLeftStick ? 0 : 1,
      curve.innerDeadzone.clamp(0, 50),
      curve.outerDeadzone.clamp(50, 100),
      (curve.curvePoint1X * 100).round().clamp(0, 100),
      (curve.curvePoint1Y * 100).round().clamp(0, 100),
      (curve.curvePoint2X * 100).round().clamp(0, 100),
      (curve.curvePoint2Y * 100).round().clamp(0, 100),
      (curve.sensitivityX * 20).round().clamp(1, 255),
      (curve.sensitivityY * 20).round().clamp(1, 255),
      curve.invertY ? 1 : 0,
    ];
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadRockerCurve,
      payload: payload,
    );
  }

  /// Encode Trigger travel & hair-trigger mode.
  static List<Uint8List> encodeTrigger({
    required ConnectedDeviceState device,
    required TriggerConfig trigger,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadTrigger,
      payload: [
        trigger.leftStartDeadzone.clamp(0, 50),
        trigger.leftEndLimit.clamp(50, 100),
        trigger.leftHairTrigger ? 1 : 0,
        trigger.rightStartDeadzone.clamp(0, 50),
        trigger.rightEndLimit.clamp(50, 100),
        trigger.rightHairTrigger ? 1 : 0,
      ],
    );
  }

  /// Encode Vibration motor settings.
  static List<Uint8List> encodeVibration({
    required ConnectedDeviceState device,
    required VibrationConfig vib,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadVibration,
      payload: [
        vib.enabled ? 1 : 0,
        vib.leftMotorIntensity.clamp(0, 100),
        vib.rightMotorIntensity.clamp(0, 100),
        vib.continuousVibration ? 1 : 0,
      ],
    );
  }

  /// Encode Gyroscope / Motion control settings.
  static List<Uint8List> encodeGyro({
    required ConnectedDeviceState device,
    required GyroMotionConfig gyro,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadGyro,
      payload: [
        gyro.enabled ? 1 : 0,
        (gyro.sensitivityX * 20).round().clamp(1, 255),
        (gyro.sensitivityY * 20).round().clamp(1, 255),
        gyro.deadzone.clamp(0, 30),
        (gyro.invertX ? 1 : 0) | (gyro.invertY ? 2 : 0),
        gyro.outputMode == 'mouse' ? 1 : 0,
      ],
    );
  }

  /// Encode Hitbox SOCD + Tournament Lock settings.
  static List<Uint8List> encodeHitbox({
    required ConnectedDeviceState device,
    required HitboxConfig hitbox,
  }) {
    final protocol = device.profile.bleProfiles.first.protocolFamily;
    return frameCommand(
      protocolFamily: protocol,
      command: cmdUploadHitbox,
      payload: [
        hitbox.socdMode.index & 0xFF,
        hitbox.tournamentLockEnabled ? 1 : 0,
        hitbox.debounceMs.clamp(0, 20),
      ],
    );
  }

  /// Verify a received BLE response packet checksum.
  static bool verifyFrameChecksum(Uint8List frame) {
    if (frame.length < 6) return false;
    final body = frame.sublist(2, frame.length - 1);
    return computeChecksum(body) == frame.last;
  }
}
