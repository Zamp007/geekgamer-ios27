import Foundation
import GameController
import CoreHaptics
import Flutter

/// Native iOS GameController manager reconstructed from Runner (`_TtC6Runner17GamepadController`),
/// extended with CoreHaptics vibration, DualSense/DualShock touchpad, and iPega PG-9116 recognition.
@objc final class GamepadController: NSObject, FlutterStreamHandler {
    static let methodChannelName = "com.geekwon.geekgamer/gamepad"
    static let eventChannelName = "com.geekwon.geekgamer/gamepad_events"

    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private var eventSink: FlutterEventSink?

    // Preserved Swift reflection properties observed in Runner binary
    var stickThreshold: Float = 0.15
    var dirDpad: String = "center"
    var dirLStick: String = "center"
    var dirRStick: String = "center"

    private var hapticEngine: CHHapticEngine?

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

    func startObserving() {
        let nc = NotificationCenter.default
        nc.addObserver(
            self,
            selector: #selector(controllerDidConnect(_:)),
            name: .GCControllerDidConnect,
            object: nil
        )
        nc.addObserver(
            self,
            selector: #selector(controllerDidDisconnect(_:)),
            name: .GCControllerDidDisconnect,
            object: nil
        )

        for controller in GCController.controllers() {
            attach(controller)
        }
    }

    func stopObserving() {
        NotificationCenter.default.removeObserver(self)
        hapticEngine?.stop(completionHandler: nil)
    }

    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getConnectedControllers":
            let list = GCController.controllers().map { describeController($0) }
            result(list)

        case "setStickThreshold":
            if let args = call.arguments as? [String: Any],
               let threshold = args["threshold"] as? Double {
                stickThreshold = Float(max(0.0, min(0.9, threshold)))
            }
            result(["stickThreshold": stickThreshold])

        case "triggerHaptic":
            let args = call.arguments as? [String: Any]
            let intensity = Float(args?["intensity"] as? Double ?? 0.8)
            let duration = args?["durationMs"] as? Double ?? 120.0
            playRumble(intensity: intensity, durationSeconds: duration / 1000.0)
            result(true)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    @objc private func controllerDidConnect(_ notification: Notification) {
        guard let controller = notification.object as? GCController else { return }
        attach(controller)
        emit([
            "type": "controllerConnected",
            "controller": describeController(controller)
        ])
    }

    @objc private func controllerDidDisconnect(_ notification: Notification) {
        guard let controller = notification.object as? GCController else { return }
        emit([
            "type": "controllerDisconnected",
            "vendorName": controller.vendorName ?? "Unknown Controller"
        ])
    }

    private func describeController(_ controller: GCController) -> [String: Any] {
        let vendor = controller.vendorName ?? "Game Controller"
        let lower = vendor.lowercased()
        let isIPega9116 = lower.contains("9116") || lower.contains("pg-9116") || lower.contains("ipega")
        var batteryLevel: Double = -1.0
        if #available(iOS 14.0, *), let battery = controller.battery {
            batteryLevel = Double(battery.batteryLevel)
        }
        return [
            "vendorName": vendor,
            "productCategory": controller.productCategory,
            "isExtended": controller.extendedGamepad != nil,
            "isIPega9116": isIPega9116,
            "batteryLevel": batteryLevel,
            "hasHaptics": controller.haptics != nil
        ]
    }

    private func attach(_ controller: GCController) {
        guard let pad = controller.extendedGamepad else { return }
        let vendor = controller.vendorName ?? "Game Controller"

        bindButton(pad.buttonA, name: "A", vendor: vendor)
        bindButton(pad.buttonB, name: "B", vendor: vendor)
        bindButton(pad.buttonX, name: "X", vendor: vendor)
        bindButton(pad.buttonY, name: "Y", vendor: vendor)
        bindButton(pad.leftShoulder, name: "L1", vendor: vendor)
        bindButton(pad.rightShoulder, name: "R1", vendor: vendor)
        bindButton(pad.leftTrigger, name: "L2", vendor: vendor)
        bindButton(pad.rightTrigger, name: "R2", vendor: vendor)
        if let l3 = pad.leftThumbstickButton { bindButton(l3, name: "L3", vendor: vendor) }
        if let r3 = pad.rightThumbstickButton { bindButton(r3, name: "R3", vendor: vendor) }
        bindButton(pad.buttonMenu, name: "START", vendor: vendor)
        if let opts = pad.buttonOptions { bindButton(opts, name: "SELECT", vendor: vendor) }
        if #available(iOS 14.0, *), let home = pad.buttonHome {
            bindButton(home, name: "HOME", vendor: vendor)
        }

        pad.dpad.valueChangedHandler = { [weak self] _, x, y in
            guard let self = self else { return }
            self.dirDpad = self.resolveDirection(x: x, y: y, threshold: 0.5)
            self.emit([
                "type": "dpad",
                "x": Double(x),
                "y": Double(y),
                "direction": self.dirDpad,
                "vendorName": vendor
            ])
        }

        pad.leftThumbstick.valueChangedHandler = { [weak self] _, x, y in
            guard let self = self else { return }
            self.dirLStick = self.resolveDirection(x: x, y: y, threshold: self.stickThreshold)
            self.emit([
                "type": "leftStick",
                "x": Double(x),
                "y": Double(y),
                "direction": self.dirLStick,
                "vendorName": vendor
            ])
        }

        pad.rightThumbstick.valueChangedHandler = { [weak self] _, x, y in
            guard let self = self else { return }
            self.dirRStick = self.resolveDirection(x: x, y: y, threshold: self.stickThreshold)
            self.emit([
                "type": "rightStick",
                "x": Double(x),
                "y": Double(y),
                "direction": self.dirRStick,
                "vendorName": vendor
            ])
        }

        if #available(iOS 14.5, *), let dualSense = pad as? GCDualSenseGamepad {
            dualSense.touchpadPrimary.valueChangedHandler = { [weak self] _, x, y in
                self?.emit(["type": "touchpad", "finger": 0, "x": Double(x), "y": Double(y), "vendorName": vendor])
            }
            dualSense.touchpadButton.pressedChangedHandler = { [weak self] _, value, pressed in
                self?.emit(["type": "button", "name": "TOUCHPAD", "pressed": pressed, "value": Double(value), "vendorName": vendor])
            }
        }
    }

    private func bindButton(_ button: GCControllerButtonInput, name: String, vendor: String) {
        button.valueChangedHandler = { [weak self] _, value, pressed in
            self?.emit([
                "type": "button",
                "name": name,
                "pressed": pressed,
                "value": Double(value),
                "vendorName": vendor
            ])
        }
    }

    private func resolveDirection(x: Float, y: Float, threshold: Float) -> String {
        if abs(x) < threshold && abs(y) < threshold { return "center" }
        var dir = ""
        if y > threshold { dir += "up" }
        else if y < -threshold { dir += "down" }
        if x < -threshold { dir += dir.isEmpty ? "left" : "_left" }
        else if x > threshold { dir += dir.isEmpty ? "right" : "_right" }
        return dir.isEmpty ? "center" : dir
    }

    private func playRumble(intensity: Float, durationSeconds: Double) {
        guard #available(iOS 14.0, *),
              let controller = GCController.controllers().first,
              let haptics = controller.haptics,
              let engine = haptics.createEngine(withLocality: .default) else {
            return
        }
        do {
            try engine.start()
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            let power = CHHapticEventParameter(parameterID: .hapticIntensity, value: max(0.0, min(1.0, intensity)))
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [power, sharpness],
                relativeTime: 0,
                duration: max(0.02, durationSeconds)
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
            self.hapticEngine = engine
        } catch {
            // Haptics unavailable on this device
        }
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
