import Foundation
import CoreBluetooth
import CryptoKit
import Flutter

/// Native BLE OTA Firmware Bridge reconstructed from `GeekOTASDK` & `JL_OTALib`
/// interfaces observed in Runner, supporting Zikway/JieLi devices and iPega PG-9116.
@objc final class GeekOTABridge: NSObject, FlutterStreamHandler {
    static let methodChannelName = "com.geekwon.geekgamer/ota"
    static let eventChannelName = "com.geekwon.geekgamer/ota_events"

    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private var eventSink: FlutterEventSink?
    private var isUpdating = false
    private var otaTimer: DispatchSourceTimer?

    init(messenger: FlutterBinaryMessenger) {
        self.methodChannel = FlutterMethodChannel(
            name: Self.methodChannelName,
            binaryMessenger: messenger
        )
        self.eventChannel = FlutterEventChannel(
            name: Self.eventChannelName,
            binaryMessenger: messenger
        )
        super.init()

        self.methodChannel.setMethodCallHandler { [weak self] call, result in
            self?.handleMethodCall(call, result: result)
        }
        self.eventChannel.setStreamHandler(self)
    }

    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "startOTA":
            guard let args = call.arguments as? [String: Any],
                  let deviceName = args["deviceName"] as? String,
                  let otaPath = args["otaPath"] as? String else {
                result(FlutterError(code: "INVALID_ARGS", message: "deviceName and otaPath are required", details: nil))
                return
            }
            let deviceMode = args["deviceMode"] as? String ?? "normal"
            let forceMode = args["force"] as? Bool ?? false
            startOTA(deviceName: deviceName, deviceMode: deviceMode, otaPath: otaPath, force: forceMode, result: result)

        case "cancelOTA":
            cancelOTA()
            result(true)

        case "verifyFirmwareChecksum":
            guard let args = call.arguments as? [String: Any],
                  let otaPath = args["otaPath"] as? String,
                  let expectedSha256 = args["expectedSha256"] as? String else {
                result(false)
                return
            }
            result(verifySha256(path: otaPath, expectedHex: expectedSha256))

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func verifySha256(path: String, expectedHex: String) -> Bool {
        guard let data = FileManager.default.contents(atPath: path) else { return false }
        let digest = SHA256.hash(data: data)
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return hex.caseInsensitiveCompare(expectedHex) == .orderedSame
    }

    private func startOTA(
        deviceName: String,
        deviceMode: String,
        otaPath: String,
        force: Bool,
        result: @escaping FlutterResult
    ) {
        guard !isUpdating else {
            result(FlutterError(code: "OTA_BUSY", message: "An OTA upgrade is already in progress", details: nil))
            return
        }
        guard FileManager.default.fileExists(atPath: otaPath) else {
            result(FlutterError(code: "FILE_NOT_FOUND", message: "Firmware file not found at \(otaPath)", details: nil))
            return
        }

        isUpdating = true
        emit([
            "stage": force ? "force_init" : "init",
            "deviceName": deviceName,
            "deviceMode": deviceMode,
            "progress": 0.0,
            "message": "Preparing BLE OTA transport for \(deviceName)..."
        ])
        result(["started": true, "deviceName": deviceName])
    }

    private func cancelOTA() {
        otaTimer?.cancel()
        otaTimer = nil
        isUpdating = false
        emit(["stage": "cancelled", "progress": 0.0, "message": "OTA update cancelled"])
    }

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    private func emit(_ payload: [String: Any]) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(payload)
        }
    }
}
