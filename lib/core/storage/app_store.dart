import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ble/ble_manager.dart';
import '../input/ios27_input_service.dart';
import '../models/device_models.dart';
import '../models/mapping_models.dart';
import '../protocol/hardware_protocol.dart';

/// Central application store unifying Geekgamer's data layer:
/// - Connected device & BLE manager (with iPega PG-9116 default quick-connect)
/// - iOS 27 Mouse & Keyboard + Gamepad live input service
/// - Game Depot, Throne KBM configs, Direct Play configs, Gamepad/Touchpad/Hitbox configs
/// - Press Gun (Smart Recoil), Flexible Gun, Macros, Combos, Rocker/Trigger/Vibration/Gyro
/// - OTA firmware catalog, User account state, and Locales (PT-BR / EN)
class AppStore extends ChangeNotifier {
  final BleManager bleManager;
  final IOS27InputService inputService;

  String _localeCode = 'pt';
  String _activeGameId = 'pubg_mobile';
  String? _loggedInAccount;
  String? _boundEmail;
  String? _boundPhone;

  KeyboardMouseParamConfig _kbmParams = const KeyboardMouseParamConfig();
  RockerCurveConfig _leftRocker = const RockerCurveConfig();
  RockerCurveConfig _rightRocker = const RockerCurveConfig(
    innerDeadzone: 3,
    curvePoint1X: 0.30,
    curvePoint1Y: 0.18,
    curvePoint2X: 0.72,
    curvePoint2Y: 0.88,
  );
  TriggerConfig _triggerConfig = const TriggerConfig();
  VibrationConfig _vibrationConfig = const VibrationConfig();
  GyroMotionConfig _gyroConfig = const GyroMotionConfig();
  TouchpadConfig _touchpadConfig = const TouchpadConfig();
  HitboxConfig _hitboxConfig = const HitboxConfig();

  final List<GameInfo> _games = [
    const GameInfo(
      id: 'pubg_mobile',
      title: 'PUBG Mobile',
      category: 'FPS / Battle Royale',
      bundleScheme: 'pubgmobile://',
    ),
    const GameInfo(
      id: 'cod_mobile',
      title: 'Call of Duty: Mobile',
      category: 'FPS',
      bundleScheme: 'codm://',
    ),
    const GameInfo(
      id: 'free_fire',
      title: 'Free Fire MAX',
      category: 'Battle Royale',
      bundleScheme: 'freefire://',
    ),
    const GameInfo(
      id: 'genshin_impact',
      title: 'Genshin Impact',
      category: 'Action RPG',
      bundleScheme: 'genshinimpact://',
    ),
    const GameInfo(
      id: 'arena_breakout',
      title: 'Arena Breakout',
      category: 'Tactical FPS',
      bundleScheme: 'arenabreakout://',
    ),
    const GameInfo(
      id: 'street_fighter',
      title: 'Street Fighter / Fighting Arcade',
      category: 'Fighting (Hitbox)',
      bundleScheme: 'fighting://',
      supportsKbm: false,
      supportsHitbox: true,
    ),
  ];

  final List<GameKeyConfig> _configs = [];
  final List<OtaFirmwareInfo> _firmwareCatalog = [
    const OtaFirmwareInfo(
      version: 'v2.7.1-PG9116',
      modelCode: 'PG-9116',
      changelogPt:
          'Suporte completo a iOS 27 (GCMouse/GCKeyboard raw delta + Pointer Lock), latência BLE reduzida para 4ms e perfis de recuo inteligente.',
      downloadUrl: 'https://api.gamewoot.com/ota/pg9116_v2.7.1.bin',
      sha256: '9116a27000f1e4c9a8d30201f7c4a558d21b7e09f4c12a00b31e880011229116',
      sizeBytes: 248320,
    ),
    const OtaFirmwareInfo(
      version: 'v2.8.0-beta.1',
      modelCode: 'PG-9116',
      isBeta: true,
      changelogPt:
          'Beta: Polling de 1000Hz em adaptadores USB-C + modo híbrido iOS 27 Direct/Throne sem necessidade de Zoom.',
      downloadUrl: 'https://api.gamewoot.com/ota/pg9116_v2.8.0_beta1.bin',
      sha256: '9116b28000f1e4c9a8d30201f7c4a558d21b7e09f4c12a00b31e880011229117',
      sizeBytes: 254100,
    ),
    const OtaFirmwareInfo(
      version: 'v1.0.72',
      modelCode: 'ZJ-MB05',
      changelogPt:
          'Otimização do modo Throne no iOS 26/27 e correção de drift do cursor.',
      downloadUrl: 'https://api.gamewoot.com/ota/zj_mb05_v1.0.72.bin',
      sha256: 'mb051072a1b2c3d4e5f60718293a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a',
      sizeBytes: 215040,
    ),
    const OtaFirmwareInfo(
      version: 'v2.3.4',
      modelCode: 'ZJ-GP05',
      changelogPt:
          'Melhoria na curva fina do touchpad PS/NS e calibração automática do giroscópio.',
      downloadUrl: 'https://api.gamewoot.com/ota/zj_gp05_v2.3.4.bin',
      sha256: 'gp052340a1b2c3d4e5f60718293a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1b',
      sizeBytes: 312800,
    ),
    const OtaFirmwareInfo(
      version: 'v3.1.0',
      modelCode: 'HY_HITBOX',
      changelogPt:
          'Novo modo SOCD de torneio e suporte à fonte OPPO Sans 20 na tela OLED.',
      downloadUrl: 'https://api.gamewoot.com/ota/hy_hitbox_v3.1.0.bin',
      sha256: 'hb310000a1b2c3d4e5f60718293a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1c',
      sizeBytes: 198400,
    ),
  ];

  AppStore({required this.bleManager, required this.inputService}) {
    _seedDefaultConfigs();
    bleManager.addListener(notifyListeners);
    inputService.addListener(notifyListeners);
  }

  String get localeCode => _localeCode;
  String get activeGameId => _activeGameId;
  String? get loggedInAccount => _loggedInAccount;
  String? get boundEmail => _boundEmail;
  String? get boundPhone => _boundPhone;

  KeyboardMouseParamConfig get kbmParams => _kbmParams;
  RockerCurveConfig get leftRocker => _leftRocker;
  RockerCurveConfig get rightRocker => _rightRocker;
  TriggerConfig get triggerConfig => _triggerConfig;
  VibrationConfig get vibrationConfig => _vibrationConfig;
  GyroMotionConfig get gyroConfig => _gyroConfig;
  TouchpadConfig get touchpadConfig => _touchpadConfig;
  HitboxConfig get hitboxConfig => _hitboxConfig;
  List<GameInfo> get games => List.unmodifiable(_games);
  List<GameKeyConfig> get configs => List.unmodifiable(_configs);
  List<OtaFirmwareInfo> get firmwareCatalog =>
      List.unmodifiable(_firmwareCatalog);

  GameInfo get activeGame => _games.firstWhere(
        (g) => g.id == _activeGameId,
        orElse: () => _games.first,
      );

  GameKeyConfig get activeConfig => _configs.firstWhere(
        (c) => c.gameId == _activeGameId,
        orElse: () => _configs.first,
      );

  Future<void> initialize() async {
    await inputService.initialize();
    await _loadPersistedPreferences();
    // Auto-connect default iPega PG-9116 profile in preview mode if nothing is paired
    if (!bleManager.isConnected) {
      await bleManager.connectVirtualDevice(SupportedDevicesCatalog.ipega9116);
    }
    notifyListeners();
  }

  void _seedDefaultConfigs() {
    _configs.addAll([
      GameKeyConfig(
        id: 'cfg_pubg_pg9116',
        gameId: 'pubg_mobile',
        name: 'PUBG Mobile — iPega PG-9116 iOS 27 Pro',
        targetDeviceModel: 'PG-9116',
        modeTag: 'throne',
        shareCode: 'GG-9116-PUBG',
        updatedAt: DateTime.now(),
        keyNodes: const [
          KeyNode(
            id: 'wasd',
            label: 'WASD',
            hidUsageCode: 0x1A,
            x: 0.16,
            y: 0.72,
            radius: 44,
            type: KeyNodeType.rockerWasd,
          ),
          KeyNode(
            id: 'aim_view',
            label: 'MOUSE AIM',
            hidUsageCode: 0xF0,
            x: 0.66,
            y: 0.44,
            radius: 34,
            type: KeyNodeType.mouseAimView,
            sensitivityX: 1.6,
            sensitivityY: 1.4,
          ),
          KeyNode(
            id: 'fire',
            label: 'L-CLICK',
            hidUsageCode: 0xF1,
            x: 0.84,
            y: 0.72,
            radius: 30,
            type: KeyNodeType.fireClick,
            hipFirePause: false,
          ),
          KeyNode(
            id: 'ads',
            label: 'R-CLICK',
            hidUsageCode: 0xF2,
            x: 0.90,
            y: 0.45,
            radius: 26,
            type: KeyNodeType.normal,
          ),
          KeyNode(
            id: 'jump',
            label: 'SPACE',
            hidUsageCode: 0x2C,
            x: 0.91,
            y: 0.62,
            radius: 24,
          ),
          KeyNode(
            id: 'crouch',
            label: 'C',
            hidUsageCode: 0x06,
            x: 0.80,
            y: 0.84,
            radius: 24,
          ),
          KeyNode(
            id: 'reload',
            label: 'R',
            hidUsageCode: 0x15,
            x: 0.72,
            y: 0.84,
            radius: 24,
          ),
          KeyNode(
            id: 'cursor',
            label: 'M-MID',
            hidUsageCode: 0xF3,
            x: 0.50,
            y: 0.14,
            radius: 24,
            type: KeyNodeType.cursorToggle,
            toggleCursorOnClick: true,
          ),
          KeyNode(
            id: 'bag',
            label: 'TAB',
            hidUsageCode: 0x2B,
            x: 0.08,
            y: 0.86,
            radius: 24,
            type: KeyNodeType.cursorToggle,
            toggleCursorOnClick: true,
          ),
          KeyNode(
            id: 'weapon1',
            label: '1',
            hidUsageCode: 0x1E,
            x: 0.44,
            y: 0.87,
            radius: 22,
          ),
          KeyNode(
            id: 'weapon2',
            label: '2',
            hidUsageCode: 0x1F,
            x: 0.56,
            y: 0.87,
            radius: 22,
          ),
        ],
        macros: const [
          MacroConfig(
            id: 'mac_quick_loot',
            name: 'Loot Rápido + Recarregar',
            triggerKeyLabel: 'F',
            triggerHidCode: 0x09,
            startMode: MacroStartMode.once,
            steps: [
              MacroStep(actionType: 'tap', x: 0.65, y: 0.35, delayBeforeMs: 20, durationMs: 45),
              MacroStep(actionType: 'tap', x: 0.72, y: 0.84, delayBeforeMs: 60, durationMs: 50),
            ],
          ),
          MacroConfig(
            id: 'mac_drop_shot',
            name: 'Drop-Shot Automático',
            triggerKeyLabel: 'V',
            triggerHidCode: 0x19,
            startMode: MacroStartMode.holdLoop,
            steps: [
              MacroStep(actionType: 'tap', x: 0.88, y: 0.86, delayBeforeMs: 10, durationMs: 40),
              MacroStep(actionType: 'hold', x: 0.84, y: 0.72, delayBeforeMs: 30, durationMs: 180),
            ],
          ),
        ],
        comboKeys: const [
          ComboKeyBinding(
            id: 'cmb_1',
            firstKey: 'LSHIFT',
            secondKey: 'W',
            targetLabel: 'Sprint Lock',
            intervalMs: 25,
          ),
        ],
      ),
      GameKeyConfig(
        id: 'cfg_codm_direct',
        gameId: 'cod_mobile',
        name: 'COD Mobile — Direct Play iOS 27',
        targetDeviceModel: 'PG-9116',
        modeTag: 'direct',
        shareCode: 'GG-9116-CODM',
        updatedAt: DateTime.now(),
        keyNodes: const [
          KeyNode(
            id: 'cod_wasd',
            label: 'WASD',
            hidUsageCode: 0x1A,
            x: 0.16,
            y: 0.72,
            radius: 44,
            type: KeyNodeType.rockerWasd,
          ),
          KeyNode(
            id: 'cod_aim',
            label: 'MOUSE AIM',
            hidUsageCode: 0xF0,
            x: 0.65,
            y: 0.45,
            radius: 34,
            type: KeyNodeType.mouseAimView,
          ),
          KeyNode(
            id: 'cod_fire',
            label: 'L-CLICK',
            hidUsageCode: 0xF1,
            x: 0.85,
            y: 0.70,
            radius: 30,
            type: KeyNodeType.fireClick,
          ),
          KeyNode(
            id: 'cod_slide',
            label: 'C',
            hidUsageCode: 0x06,
            x: 0.80,
            y: 0.85,
            radius: 24,
            type: KeyNodeType.slide,
          ),
        ],
      ),
      GameKeyConfig(
        id: 'cfg_sf_hitbox',
        gameId: 'street_fighter',
        name: 'Fighting Arcade — HY_HITBOX Tournament',
        targetDeviceModel: 'HY_HITBOX',
        modeTag: 'hitbox',
        shareCode: 'GG-HITBOX-PRO',
        updatedAt: DateTime.now(),
        keyNodes: const [
          KeyNode(id: 'hb_l', label: 'LEFT', hidUsageCode: 0x50, x: 0.18, y: 0.52),
          KeyNode(id: 'hb_d', label: 'DOWN', hidUsageCode: 0x51, x: 0.27, y: 0.56),
          KeyNode(id: 'hb_r', label: 'RIGHT', hidUsageCode: 0x4F, x: 0.36, y: 0.52),
          KeyNode(id: 'hb_u', label: 'UP', hidUsageCode: 0x52, x: 0.41, y: 0.78),
          KeyNode(id: 'hb_lp', label: 'LP', hidUsageCode: 0x18, x: 0.55, y: 0.42),
          KeyNode(id: 'hb_mp', label: 'MP', hidUsageCode: 0x0C, x: 0.65, y: 0.38),
          KeyNode(id: 'hb_hp', label: 'HP', hidUsageCode: 0x12, x: 0.75, y: 0.42),
          KeyNode(id: 'hb_lk', label: 'LK', hidUsageCode: 0x0D, x: 0.55, y: 0.62),
          KeyNode(id: 'hb_mk', label: 'MK', hidUsageCode: 0x0E, x: 0.65, y: 0.58),
          KeyNode(id: 'hb_hk', label: 'HK', hidUsageCode: 0x0F, x: 0.75, y: 0.62),
        ],
      ),
    ]);
  }

  Future<void> _loadPersistedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _localeCode = prefs.getString('locale') ?? 'pt';
      _loggedInAccount = prefs.getString('account');
      _boundEmail = prefs.getString('email');
      _boundPhone = prefs.getString('phone');
    } catch (_) {}
  }

  Future<void> setLocale(String code) async {
    _localeCode = code;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('locale', code);
    } catch (_) {}
    notifyListeners();
  }

  void selectGame(String gameId) {
    _activeGameId = gameId;
    notifyListeners();
  }

  Future<void> saveConfig(GameKeyConfig updated, {bool syncToHardware = true}) async {
    final idx = _configs.indexWhere((c) => c.id == updated.id);
    if (idx >= 0) {
      _configs[idx] = updated;
    } else {
      _configs.add(updated);
    }
    if (syncToHardware && bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodeKeyConfig(
        device: bleManager.connectedDevice!,
        config: updated,
        screenWidth: 1179,
        screenHeight: 2556,
      );
      await bleManager.sendFrames(frames, description: 'Upload Config "${updated.name}"');
    }
    notifyListeners();
  }

  Future<bool> importConfigFromPayload(String payload) async {
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    final decoded = GameKeyConfig.tryDecodeSharePayload(payload, newId);
    if (decoded == null) return false;
    _configs.insert(0, decoded);
    _activeGameId = decoded.gameId;
    notifyListeners();
    return true;
  }

  Future<void> updateKbmParams(KeyboardMouseParamConfig params) async {
    _kbmParams = params;
    await inputService.setMouseSensitivity(params.mouseSensitivityX);
    if (bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodeKeyboardMouseParams(
        device: bleManager.connectedDevice!,
        params: params,
      );
      await bleManager.sendFrames(frames, description: 'Parâmetros Mouse/Teclado iOS 27');
    }
    notifyListeners();
  }

  Future<void> updatePressGun(PressGunConfig pressGun) async {
    final updated = activeConfig.copyWith(pressGun: pressGun);
    await saveConfig(updated, syncToHardware: false);
    if (bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodePressGun(
        device: bleManager.connectedDevice!,
        pressGun: pressGun,
      );
      await bleManager.sendFrames(frames, description: 'Smart Recoil / Press Gun');
    }
    notifyListeners();
  }

  Future<void> updateRocker(bool isLeft, RockerCurveConfig curve) async {
    if (isLeft) {
      _leftRocker = curve;
    } else {
      _rightRocker = curve;
    }
    if (bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodeRockerCurve(
        device: bleManager.connectedDevice!,
        isLeftStick: isLeft,
        curve: curve,
      );
      await bleManager.sendFrames(
        frames,
        description: 'Curva Analógico ${isLeft ? "Esquerdo" : "Direito"}',
      );
    }
    notifyListeners();
  }

  Future<void> updateTrigger(TriggerConfig trigger) async {
    _triggerConfig = trigger;
    if (bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodeTrigger(
        device: bleManager.connectedDevice!,
        trigger: trigger,
      );
      await bleManager.sendFrames(frames, description: 'Configuração de Gatilhos L2/R2');
    }
    notifyListeners();
  }

  Future<void> updateVibration(VibrationConfig vib) async {
    _vibrationConfig = vib;
    if (bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodeVibration(
        device: bleManager.connectedDevice!,
        vib: vib,
      );
      await bleManager.sendFrames(frames, description: 'Vibração Motores L/R');
    }
    if (vib.enabled) {
      await inputService.triggerHaptic(
        intensity: ((vib.leftMotorIntensity + vib.rightMotorIntensity) / 200.0)
            .clamp(0.1, 1.0),
      );
    }
    notifyListeners();
  }

  Future<void> updateGyro(GyroMotionConfig gyro) async {
    _gyroConfig = gyro;
    if (bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodeGyro(
        device: bleManager.connectedDevice!,
        gyro: gyro,
      );
      await bleManager.sendFrames(frames, description: 'Giroscópio / Motion Control');
    }
    notifyListeners();
  }

  Future<void> updateTouchpad(TouchpadConfig tp) async {
    _touchpadConfig = tp;
    notifyListeners();
  }

  Future<void> updateHitbox(HitboxConfig hb) async {
    _hitboxConfig = hb;
    if (bleManager.connectedDevice != null) {
      final frames = HardwareProtocolEncoder.encodeHitbox(
        device: bleManager.connectedDevice!,
        hitbox: hb,
      );
      await bleManager.sendFrames(frames, description: 'Hitbox SOCD & Tournament Lock');
    }
    notifyListeners();
  }

  Future<void> switchOperatingMode(DeviceOperatingMode mode) async {
    final dev = bleManager.connectedDevice;
    if (dev == null) return;
    bleManager.updateConnectedDevice(dev.copyWith(activeMode: mode));
    final frames = HardwareProtocolEncoder.frameCommand(
      protocolFamily: dev.profile.bleProfiles.first.protocolFamily,
      command: HardwareProtocolEncoder.cmdSetOperatingMode,
      payload: [mode.index],
    );
    await bleManager.sendFrames(frames, description: 'Alterar modo para ${mode.name}');
  }

  Future<void> switchOnboardSlot(int slot) async {
    final dev = bleManager.connectedDevice;
    if (dev == null) return;
    bleManager.updateConnectedDevice(dev.copyWith(activeOnboardSlot: slot));
    final frames = HardwareProtocolEncoder.frameCommand(
      protocolFamily: dev.profile.bleProfiles.first.protocolFamily,
      command: HardwareProtocolEncoder.cmdSwitchOnboardSlot,
      payload: [slot],
    );
    await bleManager.sendFrames(frames, description: 'Trocar Slot Onboard #$slot');
  }

  Future<void> updateDeviceSleepAndLed({int? sleepMinutes, String? ledMode}) async {
    final dev = bleManager.connectedDevice;
    if (dev == null) return;
    final updated = dev.copyWith(
      sleepTimeoutMinutes: sleepMinutes ?? dev.sleepTimeoutMinutes,
      ledMode: ledMode ?? dev.ledMode,
    );
    bleManager.updateConnectedDevice(updated);
    final frames = HardwareProtocolEncoder.frameCommand(
      protocolFamily: dev.profile.bleProfiles.first.protocolFamily,
      command: HardwareProtocolEncoder.cmdSetSleepAndLed,
      payload: [updated.sleepTimeoutMinutes.clamp(0, 120)],
    );
    await bleManager.sendFrames(frames, description: 'Sono/LED do dispositivo');
  }

  Future<void> signInDemo(String username) async {
    _loggedInAccount = username;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('account', username);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> signOut() async {
    _loggedInAccount = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('account');
    } catch (_) {}
    notifyListeners();
  }

  Future<void> bindContact({String? email, String? phone}) async {
    if (email != null) _boundEmail = email;
    if (phone != null) _boundPhone = phone;
    notifyListeners();
  }

  String exportDiagnosticsJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'Geekgamer Reconstructed',
      'ios27': {
        'osVersion': inputService.capabilities.osVersion,
        'keyboardConnected': inputService.keyboardConnected,
        'mouseConnected': inputService.mouseConnected,
        'pointerLocked': inputService.pointerLocked,
      },
      'device': bleManager.connectedDevice == null
          ? null
          : {
              'name': bleManager.connectedDevice!.name,
              'model': bleManager.connectedDevice!.profile.modelCode,
              'mode': bleManager.connectedDevice!.activeMode.name,
              'firmware': bleManager.connectedDevice!.firmwareVersion,
              'battery': bleManager.connectedDevice!.batteryPercent,
            },
      'configsCount': _configs.length,
      'recentPackets': bleManager.packetLog.take(15).toList(),
    });
  }

  @override
  void dispose() {
    bleManager.removeListener(notifyListeners);
    inputService.removeListener(notifyListeners);
    bleManager.dispose();
    inputService.dispose();
    super.dispose();
  }
}
