import 'package:flutter/foundation.dart';

enum DeviceCategory {
  throneKbm,
  gamepad,
  gamepadTouchpad,
  hitbox,
  directPlay,
}

enum DeviceOperatingMode {
  throneKbm,
  iosDirectPlay,
  nativeGamepad,
  switchMode,
  psMode,
  pcMode,
  hitboxMode,
}

enum ConnectionTransport {
  bluetooth,
  wireless24G,
  wiredUsb,
}

@immutable
class BleProfileSpec {
  final String serviceUuid;
  final String writeCharUuid;
  final String notifyCharUuid;
  final String cccdUuid;
  final String protocolFamily; // 'zikway_ae40' | 'ipega_9116' | 'hid_1812'

  const BleProfileSpec({
    required this.serviceUuid,
    required this.writeCharUuid,
    required this.notifyCharUuid,
    this.cccdUuid = '00002902-0000-1000-8000-00805f9b34fb',
    required this.protocolFamily,
  });

  /// Primary Geekgamer / Zikway BLE GATT profile observed in App.framework/App.
  static const zikwayPrimary = BleProfileSpec(
    serviceUuid: '0000ae40-0000-1000-8000-00805f9b34fb',
    writeCharUuid: '0000ae41-0000-1000-8000-00805f9b34fb',
    notifyCharUuid: '0000ae42-0000-1000-8000-00805f9b34fb',
    protocolFamily: 'zikway_ae40',
  );

  /// iPega PG-9116 BLE GATT profile (ShootingPlus / Direct Play / KBM Converter).
  static const ipega9116Primary = BleProfileSpec(
    serviceUuid: '0000fff0-0000-1000-8000-00805f9b34fb',
    writeCharUuid: '0000fff2-0000-1000-8000-00805f9b34fb',
    notifyCharUuid: '0000fff1-0000-1000-8000-00805f9b34fb',
    protocolFamily: 'ipega_9116',
  );

  /// Alternate iPega PG-9116 FFE0 GATT channel used on newer firmware revisions.
  static const ipega9116Alternate = BleProfileSpec(
    serviceUuid: '0000ffe0-0000-1000-8000-00805f9b34fb',
    writeCharUuid: '0000ffe1-0000-1000-8000-00805f9b34fb',
    notifyCharUuid: '0000ffe2-0000-1000-8000-00805f9b34fb',
    protocolFamily: 'ipega_9116',
  );

  static const hidOverGatt = BleProfileSpec(
    serviceUuid: '00001812-0000-1000-8000-00805f9b34fb',
    writeCharUuid: '00002a4d-0000-1000-8000-00805f9b34fb',
    notifyCharUuid: '00002a4d-0000-1000-8000-00805f9b34fb',
    protocolFamily: 'hid_1812',
  );

  static const List<BleProfileSpec> allSupported = [
    zikwayPrimary,
    ipega9116Primary,
    ipega9116Alternate,
    hidOverGatt,
  ];
}

@immutable
class SupportedDeviceProfile {
  final String modelCode;
  final String displayName;
  final String brand;
  final DeviceCategory category;
  final String svgAssetPath;
  final List<String> bleNamePrefixes;
  final List<DeviceOperatingMode> supportedModes;
  final List<BleProfileSpec> bleProfiles;
  final bool supportsMouseKeyboard;
  final bool supportsIos27NativeKbm;
  final bool supportsSmartRecoil;
  final bool supportsTouchpad;
  final bool supportsGyro;
  final bool supportsVibration;
  final bool supportsHitbox;
  final bool supportsOta;
  final int maxOnboardSlots;
  final String descriptionPt;

  const SupportedDeviceProfile({
    required this.modelCode,
    required this.displayName,
    required this.brand,
    required this.category,
    required this.svgAssetPath,
    required this.bleNamePrefixes,
    required this.supportedModes,
    required this.bleProfiles,
    this.supportsMouseKeyboard = false,
    this.supportsIos27NativeKbm = true,
    this.supportsSmartRecoil = false,
    this.supportsTouchpad = false,
    this.supportsGyro = false,
    this.supportsVibration = false,
    this.supportsHitbox = false,
    this.supportsOta = true,
    this.maxOnboardSlots = 4,
    required this.descriptionPt,
  });

  bool matchesDeviceName(String rawName) {
    final upper = rawName.trim().toUpperCase();
    if (upper.isEmpty) return false;
    for (final prefix in bleNamePrefixes) {
      if (upper.contains(prefix.toUpperCase())) {
        return true;
      }
    }
    return false;
  }
}

/// Complete catalog of Geekgamer hardware profiles reconstructed from IPA
/// plus first-class iPega PG-9116 support.
class SupportedDevicesCatalog {
  static const ipega9116 = SupportedDeviceProfile(
    modelCode: 'PG-9116',
    displayName: 'iPega PG-9116',
    brand: 'iPega',
    category: DeviceCategory.throneKbm,
    svgAssetPath: 'assets/images/roc/PG-9116.svg',
    bleNamePrefixes: [
      'PG-9116',
      'PG9116',
      'IPEGA-9116',
      'IPEGA 9116',
      'IPEGA_9116',
      '9116',
      'SHOOTINGPLUS',
    ],
    supportedModes: [
      DeviceOperatingMode.throneKbm,
      DeviceOperatingMode.iosDirectPlay,
      DeviceOperatingMode.nativeGamepad,
      DeviceOperatingMode.pcMode,
    ],
    bleProfiles: [
      BleProfileSpec.ipega9116Primary,
      BleProfileSpec.ipega9116Alternate,
      BleProfileSpec.zikwayPrimary,
      BleProfileSpec.hidOverGatt,
    ],
    supportsMouseKeyboard: true,
    supportsIos27NativeKbm: true,
    supportsSmartRecoil: true,
    supportsTouchpad: false,
    supportsGyro: false,
    supportsVibration: false,
    supportsHitbox: false,
    supportsOta: true,
    maxOnboardSlots: 8,
    descriptionPt:
        'Conversor Bluetooth de teclado e mouse iPega PG-9116 com suporte completo a iOS 27 (GCMouse/GCKeyboard/Pointer Lock), Modo Throne, Direct Play, Smart Recoil e Macros.',
  );

  static const zjMb05 = SupportedDeviceProfile(
    modelCode: 'ZJ-MB05',
    displayName: 'Qibing ZJ-MB05',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.throneKbm,
    svgAssetPath: 'assets/images/roc/ZJ-MB05.svg',
    bleNamePrefixes: ['ZJ-MB05', 'MB05', 'GEEKGAMER-MB05'],
    supportedModes: [
      DeviceOperatingMode.throneKbm,
      DeviceOperatingMode.iosDirectPlay,
      DeviceOperatingMode.pcMode,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsMouseKeyboard: true,
    supportsIos27NativeKbm: true,
    supportsSmartRecoil: true,
    maxOnboardSlots: 8,
    descriptionPt:
        'Conversor teclado e mouse ZJ-MB05 com controle inteligente de recuo, macros em nuvem e mapeamento Throne.',
  );

  static const zjMb07 = SupportedDeviceProfile(
    modelCode: 'ZJ-MB07',
    displayName: 'Geekwon ZJ-MB07',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.throneKbm,
    svgAssetPath: 'assets/images/roc/ZJ-MB07.svg',
    bleNamePrefixes: ['ZJ-MB07', 'ZJ-MB06', 'MB07', 'MB06'],
    supportedModes: [
      DeviceOperatingMode.throneKbm,
      DeviceOperatingMode.iosDirectPlay,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsMouseKeyboard: true,
    supportsIos27NativeKbm: true,
    supportsSmartRecoil: true,
    maxOnboardSlots: 8,
    descriptionPt:
        'Conversor teclado e mouse ZJ-MB06/MB07 de alta taxa de polling com suporte nativo iOS 27.',
  );

  static const zjGp05 = SupportedDeviceProfile(
    modelCode: 'ZJ-GP05',
    displayName: 'Xuanji ZJ-GP05',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.gamepadTouchpad,
    svgAssetPath: 'assets/images/roc/ZJ-GP05.svg',
    bleNamePrefixes: ['ZJ-GP05', 'ZJ-GP05_PS', 'ZJ-GP05_NS', 'GP05'],
    supportedModes: [
      DeviceOperatingMode.nativeGamepad,
      DeviceOperatingMode.iosDirectPlay,
      DeviceOperatingMode.psMode,
      DeviceOperatingMode.switchMode,
      DeviceOperatingMode.pcMode,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary, BleProfileSpec.hidOverGatt],
    supportsTouchpad: true,
    supportsGyro: true,
    supportsVibration: true,
    maxOnboardSlots: 4,
    descriptionPt:
        'Controle gamer com touchpad integrado, giroscópio 6 eixos, curva de resposta e vibração ajustável.',
  );

  static const hyHitbox = SupportedDeviceProfile(
    modelCode: 'HY_HITBOX',
    displayName: 'HY Hitbox / v3',
    brand: 'Geekwon / HY',
    category: DeviceCategory.hitbox,
    svgAssetPath: 'assets/images/roc/HY_HITBOX.svg',
    bleNamePrefixes: ['HY_HITBOX', 'HY_HITBOX_v3', 'HITBOX'],
    supportedModes: [
      DeviceOperatingMode.hitboxMode,
      DeviceOperatingMode.pcMode,
      DeviceOperatingMode.psMode,
      DeviceOperatingMode.switchMode,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsHitbox: true,
    maxOnboardSlots: 6,
    descriptionPt:
        'Controle arcade all-button Hitbox com trava de torneio, SOCD, upload de fontes OLED e biblioteca de jogos de luta.',
  );

  static const zjAb05 = SupportedDeviceProfile(
    modelCode: 'ZJ-AB05',
    displayName: 'Geekwon ZJ-AB05 / Q / X',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.gamepad,
    svgAssetPath: 'assets/images/roc/ZJ-AB05.svg',
    bleNamePrefixes: ['ZJ-AB05', 'ZJ-AB05Q', 'ZJ-AB05X', 'AB05'],
    supportedModes: [
      DeviceOperatingMode.nativeGamepad,
      DeviceOperatingMode.iosDirectPlay,
      DeviceOperatingMode.switchMode,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsGyro: true,
    supportsVibration: true,
    descriptionPt: 'Controle série AB05 com modo direto iOS, gatilhos ajustáveis e macros onboard.',
  );

  static const zjAb08 = SupportedDeviceProfile(
    modelCode: 'ZJ-AB08',
    displayName: 'Geekwon ZJ-AB08',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.gamepad,
    svgAssetPath: 'assets/images/roc/ZJ-AB08.svg',
    bleNamePrefixes: ['ZJ-AB08', 'AB08'],
    supportedModes: [
      DeviceOperatingMode.nativeGamepad,
      DeviceOperatingMode.iosDirectPlay,
      DeviceOperatingMode.pcMode,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsGyro: true,
    supportsVibration: true,
    descriptionPt: 'Controle série AB08 com analógicos Hall, ajuste de zona morta e vibração.',
  );

  static const zjM20 = SupportedDeviceProfile(
    modelCode: 'ZJ-M20',
    displayName: 'Geekwon ZJ-M20 / M20BT',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.directPlay,
    svgAssetPath: 'assets/images/roc/ZJ-M20.svg',
    bleNamePrefixes: ['ZJ-M20', 'ZJ-M20BT', 'M20'],
    supportedModes: [
      DeviceOperatingMode.iosDirectPlay,
      DeviceOperatingMode.nativeGamepad,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsGyro: true,
    descriptionPt: 'Controle telescópico Bluetooth ZJ-M20/M20BT para jogos mobile.',
  );

  static const zjGm7 = SupportedDeviceProfile(
    modelCode: 'ZJ-GM7',
    displayName: 'Geekwon ZJ-GM7',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.gamepad,
    svgAssetPath: 'assets/images/roc/ZJ-GM7.svg',
    bleNamePrefixes: ['ZJ-GM7', 'GM7'],
    supportedModes: [
      DeviceOperatingMode.nativeGamepad,
      DeviceOperatingMode.iosDirectPlay,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsVibration: true,
    descriptionPt: 'Controle gamer série GM7 com mapeamento direto e macros.',
  );

  static const zjJg07b = SupportedDeviceProfile(
    modelCode: 'ZJ-JG07B',
    displayName: 'Geekwon ZJ-JG07B / ZPH',
    brand: 'Geekwon / Zikway',
    category: DeviceCategory.gamepad,
    svgAssetPath: 'assets/images/roc/common.svg',
    bleNamePrefixes: ['ZJ-JG07B', 'JG07B', 'ZJ-ZPH', 'ZPH'],
    supportedModes: [
      DeviceOperatingMode.nativeGamepad,
      DeviceOperatingMode.iosDirectPlay,
      DeviceOperatingMode.pcMode,
    ],
    bleProfiles: [BleProfileSpec.zikwayPrimary],
    supportsGyro: true,
    supportsVibration: true,
    descriptionPt: 'Controle com perfis onboard dedicados e modo streaming/emulador.',
  );

  static const List<SupportedDeviceProfile> all = [
    ipega9116,
    zjMb05,
    zjMb07,
    zjGp05,
    hyHitbox,
    zjAb05,
    zjAb08,
    zjM20,
    zjGm7,
    zjJg07b,
  ];

  static SupportedDeviceProfile? resolveByName(String name) {
    for (final profile in all) {
      if (profile.matchesDeviceName(name)) {
        return profile;
      }
    }
    return null;
  }

  static SupportedDeviceProfile resolveByModelCode(String code) {
    return all.firstWhere(
      (p) => p.modelCode.toUpperCase() == code.toUpperCase(),
      orElse: () => ipega9116,
    );
  }
}

@immutable
class ConnectedDeviceState {
  final String id;
  final String name;
  final SupportedDeviceProfile profile;
  final DeviceOperatingMode activeMode;
  final ConnectionTransport transport;
  final int batteryPercent;
  final String firmwareVersion;
  final String hardwareVersion;
  final int rssi;
  final int activeOnboardSlot;
  final int sleepTimeoutMinutes;
  final String ledMode;
  final bool isSimulated;

  const ConnectedDeviceState({
    required this.id,
    required this.name,
    required this.profile,
    required this.activeMode,
    this.transport = ConnectionTransport.bluetooth,
    this.batteryPercent = 92,
    this.firmwareVersion = 'v2.7.1',
    this.hardwareVersion = 'HW-Rev3',
    this.rssi = -48,
    this.activeOnboardSlot = 1,
    this.sleepTimeoutMinutes = 15,
    this.ledMode = 'Respiração RGB',
    this.isSimulated = false,
  });

  ConnectedDeviceState copyWith({
    DeviceOperatingMode? activeMode,
    ConnectionTransport? transport,
    int? batteryPercent,
    String? firmwareVersion,
    int? rssi,
    int? activeOnboardSlot,
    int? sleepTimeoutMinutes,
    String? ledMode,
  }) {
    return ConnectedDeviceState(
      id: id,
      name: name,
      profile: profile,
      activeMode: activeMode ?? this.activeMode,
      transport: transport ?? this.transport,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      hardwareVersion: hardwareVersion,
      rssi: rssi ?? this.rssi,
      activeOnboardSlot: activeOnboardSlot ?? this.activeOnboardSlot,
      sleepTimeoutMinutes: sleepTimeoutMinutes ?? this.sleepTimeoutMinutes,
      ledMode: ledMode ?? this.ledMode,
      isSimulated: isSimulated,
    );
  }
}
