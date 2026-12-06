import 'package:flutter_test/flutter_test.dart';
import 'package:geekgamer/core/ble/ble_manager.dart';
import 'package:geekgamer/core/input/ios27_input_service.dart';
import 'package:geekgamer/core/models/device_models.dart';
import 'package:geekgamer/core/models/mapping_models.dart';
import 'package:geekgamer/core/protocol/hardware_protocol.dart';
import 'package:geekgamer/core/storage/app_store.dart';

void main() {
  group('iPega PG-9116 Device Catalog & BLE Identification', () {
    test('recognizes PG-9116 advertised names across BLE variants', () {
      for (final name in ['PG-9116', 'iPega-9116', 'IPEGA 9116', 'PG9116_iOS', 'ShootingPlus-9116']) {
        final resolved = SupportedDevicesCatalog.resolveByName(name);
        expect(resolved, isNotNull);
        expect(resolved!.modelCode, equals('PG-9116'));
        expect(resolved.supportsMouseKeyboard, isTrue);
        expect(resolved.supportsIos27NativeKbm, isTrue);
      }
    });

    test('retains all original Geekgamer hardware profiles', () {
      for (final code in ['ZJ-MB05', 'ZJ-MB07', 'ZJ-GP05', 'HY_HITBOX', 'ZJ-AB05', 'ZJ-AB08', 'ZJ-M20', 'ZJ-GM7', 'ZJ-JG07B']) {
        final profile = SupportedDevicesCatalog.resolveByModelCode(code);
        expect(profile.modelCode, equals(code));
      }
    });
  });

  group('HardwareProtocolEncoder (Zikway AE40 & iPega PG-9116)', () {
    test('frames PG-9116 commands with AB 91 header and valid XOR checksum', () {
      final frames = HardwareProtocolEncoder.frameCommand(
        protocolFamily: 'ipega_9116',
        command: HardwareProtocolEncoder.cmdUploadMouseParams,
        payload: [0x06, 0x40, 0x01, 0xF4],
        mtuPayloadLimit: 64,
      );
      expect(frames.length, equals(1));
      expect(frames.first[0], equals(0xAB));
      expect(frames.first[1], equals(0x91));
      expect(HardwareProtocolEncoder.verifyFrameChecksum(frames.first), isTrue);
    });

    test('frames Zikway commands with A5 5A header and chunks large payloads to 20B MTU', () {
      final frames = HardwareProtocolEncoder.frameCommand(
        protocolFamily: 'zikway_ae40',
        command: HardwareProtocolEncoder.cmdUploadKeyMapping,
        payload: List<int>.filled(45, 0x33),
        mtuPayloadLimit: 20,
      );
      expect(frames.length, greaterThan(1));
      expect(frames.first[0], equals(0xA5));
      expect(frames.first[1], equals(0x5A));
    });
  });

  group('iOS 27 Mouse/Keyboard Input Service & Share Config Roundtrip', () {
    test('tracks mouse delta, mouse clicks, and key capture callback', () {
      final service = IOS27InputService();
      String? capturedLabel;
      service.onCaptureNextInput = (label, hid, source) {
        capturedLabel = '$source:$label';
      };
      service.handleSyntheticMouseMove(12.5, -4.0);
      expect(service.mouseConnected, isTrue);
      expect(service.lastMouseDeltaX, equals(12.5));

      service.handleSyntheticMouseButton('right', true);
      expect(capturedLabel, equals('mouse:MOUSE_RIGHT'));
      expect(service.pressedMouseButtons.contains('MOUSE_RIGHT'), isTrue);
    });

    test('encodes and decodes GameKeyConfig share payloads losslessly', () {
      final store = AppStore(
        bleManager: BleManager(),
        inputService: IOS27InputService(),
      );
      final encoded = store.activeConfig.encodeSharePayload();
      final decoded = GameKeyConfig.tryDecodeSharePayload(encoded, 'test_imp');
      expect(decoded, isNotNull);
      expect(decoded!.targetDeviceModel, equals('PG-9116'));
      expect(decoded.keyNodes.length, equals(store.activeConfig.keyNodes.length));
    });
  });
}
