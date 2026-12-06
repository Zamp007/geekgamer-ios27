import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../models/device_models.dart';

@immutable
class ScannedBlePeripheral {
  final String id;
  final String name;
  final int rssi;
  final SupportedDeviceProfile? matchedProfile;
  final BluetoothDevice? nativeDevice;
  final bool isVirtual;

  const ScannedBlePeripheral({
    required this.id,
    required this.name,
    required this.rssi,
    this.matchedProfile,
    this.nativeDevice,
    this.isVirtual = false,
  });
}

/// Unified BLE Manager supporting:
/// - Geekgamer / Zikway BLE GATT (`0000ae40/ae41/ae42`)
/// - iPega PG-9116 BLE GATT (`0000fff0/fff1/fff2`, `0000ffe0/ffe1/ffe2`, `00001812`)
/// - Serialized GATT write queue (`BleMessageQueue`)
/// - Virtual device connection for offline configuration & testing
class BleManager extends ChangeNotifier {
  bool _isScanning = false;
  bool _isConnecting = false;
  ConnectedDeviceState? _connectedDevice;
  BluetoothDevice? _nativeDevice;
  BluetoothCharacteristic? _writeChar;
  BluetoothCharacteristic? _notifyChar;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<List<int>>? _notifySub;

  final List<ScannedBlePeripheral> _discovered = [];
  final List<String> _packetLog = [];
  final List<Uint8List> _writeQueue = [];
  bool _drainingQueue = false;

  bool get isScanning => _isScanning;
  bool get isConnecting => _isConnecting;
  ConnectedDeviceState? get connectedDevice => _connectedDevice;
  bool get isConnected => _connectedDevice != null;
  List<ScannedBlePeripheral> get discoveredDevices =>
      List.unmodifiable(_discovered);
  List<String> get packetLog => List.unmodifiable(_packetLog);

  /// Start BLE scan for all supported Geekgamer & iPega PG-9116 devices.
  Future<void> startScan({Duration timeout = const Duration(seconds: 8)}) async {
    _isScanning = true;
    _discovered.clear();
    _log('Iniciando busca BLE (AE40 / FFF0 / FFE0 / HID 1812 — incl. iPega PG-9116)...');
    notifyListeners();

    try {
      _scanSub?.cancel();
      _scanSub = FlutterBluePlus.scanResults.listen((results) {
        for (final r in results) {
          final advName = r.advertisementData.advName.isNotEmpty
              ? r.advertisementData.advName
              : r.device.platformName;
          if (advName.isEmpty) continue;
          final matched = SupportedDevicesCatalog.resolveByName(advName);
          final id = r.device.remoteId.str;
          final idx = _discovered.indexWhere((d) => d.id == id);
          final item = ScannedBlePeripheral(
            id: id,
            name: advName,
            rssi: r.rssi,
            matchedProfile: matched,
            nativeDevice: r.device,
          );
          if (idx >= 0) {
            _discovered[idx] = item;
          } else {
            _discovered.add(item);
          }
        }
        notifyListeners();
      });

      await FlutterBluePlus.startScan(timeout: timeout);
    } catch (e) {
      _log('BLE nativo indisponível neste ambiente ($e). Use os perfis rápidos ou conecte no iPhone/iPad.');
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
    _isScanning = false;
    notifyListeners();
  }

  /// Connect to a physical BLE peripheral discovered during scan.
  Future<bool> connectToPeripheral(ScannedBlePeripheral peripheral) async {
    if (peripheral.isVirtual || peripheral.nativeDevice == null) {
      return connectVirtualDevice(
        peripheral.matchedProfile ?? SupportedDevicesCatalog.ipega9116,
      );
    }

    _isConnecting = true;
    notifyListeners();
    try {
      final dev = peripheral.nativeDevice!;
      await dev.connect(timeout: const Duration(seconds: 10));
      final services = await dev.discoverServices();
      _writeChar = null;
      _notifyChar = null;

      final profile = peripheral.matchedProfile ?? SupportedDevicesCatalog.ipega9116;

      for (final svc in services) {
        final svcUuid = svc.uuid.str.toLowerCase();
        for (final spec in BleProfileSpec.allSupported) {
          final shortSvc = spec.serviceUuid.substring(4, 8);
          if (svcUuid == spec.serviceUuid || svcUuid == shortSvc) {
            for (final c in svc.characteristics) {
              final cu = c.uuid.str.toLowerCase();
              if (c.properties.write || c.properties.writeWithoutResponse) {
                if (cu == spec.writeCharUuid ||
                    cu == spec.writeCharUuid.substring(4, 8) ||
                    _writeChar == null) {
                  _writeChar = c;
                }
              }
              if (c.properties.notify || c.properties.indicate) {
                if (cu == spec.notifyCharUuid ||
                    cu == spec.notifyCharUuid.substring(4, 8) ||
                    _notifyChar == null) {
                  _notifyChar = c;
                }
              }
            }
          }
        }
      }

      if (_notifyChar != null) {
        await _notifyChar!.setNotifyValue(true);
        _notifySub?.cancel();
        _notifySub = _notifyChar!.onValueReceived.listen((bytes) {
          _log('RX [${bytes.length}B]: ${_hex(bytes)}');
        });
      }

      _nativeDevice = dev;
      _connectedDevice = ConnectedDeviceState(
        id: peripheral.id,
        name: peripheral.name,
        profile: profile,
        activeMode: profile.supportedModes.first,
        rssi: peripheral.rssi,
        firmwareVersion: profile.modelCode == 'PG-9116' ? 'v2.7.1-PG9116' : 'v1.0.71',
      );
      _log('Conectado via BLE a ${peripheral.name} (${profile.modelCode})');
      return true;
    } catch (e) {
      _log('Falha ao conectar BLE: $e');
      return false;
    } finally {
      _isConnecting = false;
      notifyListeners();
    }
  }

  /// Connect a virtual/preview profile (e.g., iPega PG-9116, ZJ-GP05, ZJ-MB05, HY_HITBOX)
  /// so users can build, test, and save full configs before syncing to hardware.
  Future<bool> connectVirtualDevice(SupportedDeviceProfile profile) async {
    _connectedDevice = ConnectedDeviceState(
      id: 'virtual-${profile.modelCode.toLowerCase()}',
      name: '${profile.displayName} (iOS 27 Ready)',
      profile: profile,
      activeMode: profile.supportedModes.first,
      batteryPercent: 95,
      firmwareVersion: profile.modelCode == 'PG-9116' ? 'v2.7.1-PG9116' : 'v1.0.71',
      hardwareVersion: 'HW-iOS27',
      isSimulated: true,
    );
    _log('Perfil conectado: ${profile.displayName} [${profile.modelCode}]');
    notifyListeners();
    return true;
  }

  Future<void> disconnect() async {
    _notifySub?.cancel();
    try {
      await _nativeDevice?.disconnect();
    } catch (_) {}
    _nativeDevice = null;
    _writeChar = null;
    _notifyChar = null;
    _connectedDevice = null;
    _log('Dispositivo desconectado.');
    notifyListeners();
  }

  void updateConnectedDevice(ConnectedDeviceState updated) {
    _connectedDevice = updated;
    notifyListeners();
  }

  /// Enqueue BLE frames to be transmitted sequentially to the connected hardware.
  Future<void> sendFrames(List<Uint8List> frames, {String? description}) async {
    if (description != null) {
      _log('TX -> $description (${frames.length} pacote(s))');
    }
    _writeQueue.addAll(frames);
    if (!_drainingQueue) {
      await _drainQueue();
    }
  }

  Future<void> _drainQueue() async {
    _drainingQueue = true;
    try {
      while (_writeQueue.isNotEmpty) {
        final packet = _writeQueue.removeAt(0);
        if (_writeChar != null) {
          await _writeChar!.write(
            packet,
            withoutResponse: _writeChar!.properties.writeWithoutResponse,
          );
        }
        _log('TX [${packet.length}B]: ${_hex(packet)}');
        await Future<void>.delayed(const Duration(milliseconds: 12));
      }
    } catch (e) {
      _log('Erro de envio GATT: $e');
    } finally {
      _drainingQueue = false;
    }
  }

  void _log(String entry) {
    final ts = DateTime.now().toIso8601String().substring(11, 19);
    _packetLog.insert(0, '[$ts] $entry');
    if (_packetLog.length > 80) {
      _packetLog.removeLast();
    }
    notifyListeners();
  }

  String _hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');

  @override
  void dispose() {
    _scanSub?.cancel();
    _notifySub?.cancel();
    super.dispose();
  }
}
