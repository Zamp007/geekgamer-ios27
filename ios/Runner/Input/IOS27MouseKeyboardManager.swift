import Foundation
import UIKit
import GameController
import Flutter

/// Native iOS 27 (and iOS 14–27+) Mouse & Keyboard Recognition Engine.
///
/// Combines Apple's GameController framework (`GCKeyboard`, `GCMouse`),
/// UIKit indirect pointer gestures (`UIHoverGestureRecognizer`, `UIPointerInteraction`),
/// and `prefersPointerLocked` to deliver low-latency keyboard keycodes, modifier masks,
/// raw mouse deltas (dX/dY), absolute cursor coordinates, scroll wheel, and 5 mouse buttons
/// to the Flutter Geekgamer engine and BLE hardware converters (including iPega PG-9116).
@objc final class IOS27MouseKeyboardManager: NSObject, FlutterStreamHandler {
    static let methodChannelName = "com.geekwon.geekgamer/ios27_input"
    static let eventChannelName = "com.geekwon.geekgamer/ios27_input_events"

    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private weak var hostViewController: FlutterViewController?

    private var eventSink: FlutterEventSink?
    private var isObserving = false
    private var pointerLocked = false
    private var mouseSensitivity: Double = 1.0
    private var activeModifiers: Int = 0
    private var pressedKeyCodes: Set<Int> = []
    private var hoverRecognizer: UIHoverGestureRecognizer?
    private var lastCursorPosition: CGPoint = .zero

    init(messenger: FlutterBinaryMessenger, hostViewController: FlutterViewController) {
        self.methodChannel = FlutterMethodChannel(
            name: Self.methodChannelName,
            binaryMessenger: messenger
        )
        self.eventChannel = FlutterEventChannel(
            name: Self.eventChannelName,
            binaryMessenger: messenger
        )
        self.hostViewController = hostViewController
        super.init()

        self.methodChannel.setMethodCallHandler { [weak self] call, result in
            self?.handleMethodCall(call, result: result)
        }
        self.eventChannel.setStreamHandler(self)
    }

    // MARK: - Lifecycle

    func startObserving() {
        guard !isObserving else { return }
        isObserving = true

        let nc = NotificationCenter.default
        if #available(iOS 14.0, *) {
            nc.addObserver(
                self,
                selector: #selector(handleKeyboardDidConnect(_:)),
                name: .GCKeyboardDidConnect,
                object: nil
            )
            nc.addObserver(
                self,
                selector: #selector(handleKeyboardDidDisconnect(_:)),
                name: .GCKeyboardDidDisconnect,
                object: nil
            )
            nc.addObserver(
                self,
                selector: #selector(handleMouseDidConnect(_:)),
                name: .GCMouseDidConnect,
                object: nil
            )
            nc.addObserver(
                self,
                selector: #selector(handleMouseDidDisconnect(_:)),
                name: .GCMouseDidDisconnect,
                object: nil
            )

            // Attach already-connected keyboards and mice
            if let keyboard = GCKeyboard.coalesced {
                attachKeyboard(keyboard)
            }
            for mouse in GCMouse.mice() {
                attachMouse(mouse)
            }
            attachIndirectHoverFallback()
        }
    }

    func stopObserving() {
        guard isObserving else { return }
        isObserving = false
        NotificationCenter.default.removeObserver(self)

        if let recognizer = hoverRecognizer, let view = hostViewController?.view {
            view.removeGestureRecognizer(recognizer)
        }
        hoverRecognizer = nil
    }

    // MARK: - Method Channel

    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getCapabilities":
            result(buildCapabilitiesPayload())

        case "setPointerLock":
            let args = call.arguments as? [String: Any]
            let locked = args?["locked"] as? Bool ?? false
            setPointerLock(locked)
            result(["pointerLocked": pointerLocked])

        case "setMouseSensitivity":
            let args = call.arguments as? [String: Any]
            if let value = args?["sensitivity"] as? Double {
                mouseSensitivity = max(0.1, min(10.0, value))
            }
            result(["sensitivity": mouseSensitivity])

        case "getConnectedPeripherals":
            result(buildConnectedPeripheralsPayload())

        case "rescanPeripherals":
            if #available(iOS 14.0, *) {
                if let kb = GCKeyboard.coalesced {
                    attachKeyboard(kb)
                }
                for mouse in GCMouse.mice() {
                    attachMouse(mouse)
                }
            }
            result(buildConnectedPeripheralsPayload())

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func setPointerLock(_ locked: Bool) {
        pointerLocked = locked
        DispatchQueue.main.async { [weak self] in
            if let geekVC = self?.hostViewController as? GeekgamerViewController {
                geekVC.pointerLockRequested = locked
            } else if #available(iOS 14.0, *) {
                self?.hostViewController?.setNeedsUpdateOfPrefersPointerLocked()
            }
            self?.emitEvent([
                "type": "pointerLockChanged",
                "locked": locked,
                "timestamp": Date().timeIntervalSince1970 * 1000.0
            ])
        }
    }

    private func buildCapabilitiesPayload() -> [String: Any] {
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        let osVersionString = "\(osVersion.majorVersion).\(osVersion.minorVersion).\(osVersion.patchVersion)"
        let supportsIOS27Pipeline = osVersion.majorVersion >= 26
        var hasKeyboard = false
        var hasMouse = false
        if #available(iOS 14.0, *) {
            hasKeyboard = GCKeyboard.coalesced != nil
            hasMouse = !GCMouse.mice().isEmpty
        }

        return [
            "platform": "iOS",
            "osVersion": osVersionString,
            "osMajorVersion": osVersion.majorVersion,
            "ios27Compatible": true,
            "ios27NativePipelineActive": supportsIOS27Pipeline,
            "supportsIndirectInputEvents": true,
            "supportsGCKeyboard": true,
            "supportsGCMouse": true,
            "supportsPointerLock": true,
            "pointerLocked": pointerLocked,
            "keyboardConnected": hasKeyboard,
            "mouseConnected": hasMouse,
            "deviceModel": UIDevice.current.model,
            "deviceName": UIDevice.current.name,
            "screenWidth": UIScreen.main.bounds.width,
            "screenHeight": UIScreen.main.bounds.height,
            "screenScale": UIScreen.main.scale
        ]
    }

    private func buildConnectedPeripheralsPayload() -> [String: Any] {
        var keyboards: [[String: Any]] = []
        var mice: [[String: Any]] = []

        if #available(iOS 14.0, *) {
            if let kb = GCKeyboard.coalesced {
                keyboards.append([
                    "vendorName": kb.vendorName ?? "iOS Hardware Keyboard",
                    "productCategory": kb.productCategory,
                    "isCoalesced": true,
                    "isIPega9116": isIPega9116Name(kb.vendorName)
                ])
            }
            for (index, mouse) in GCMouse.mice().enumerated() {
                mice.append([
                    "index": index,
                    "vendorName": mouse.vendorName ?? "iOS HID Mouse",
                    "productCategory": mouse.productCategory,
                    "hasAuxiliaryButtons": !(mouse.mouseInput?.auxiliaryButtons?.isEmpty ?? true),
                    "isIPega9116": isIPega9116Name(mouse.vendorName)
                ])
            }
        }

        return [
            "keyboards": keyboards,
            "mice": mice,
            "pointerLocked": pointerLocked
        ]
    }

    private func isIPega9116Name(_ name: String?) -> Bool {
        guard let lower = name?.lowercased() else { return false }
        return lower.contains("9116") || lower.contains("pg-9116") || lower.contains("ipega")
    }

    // MARK: - GCKeyboard Handling (iOS 14–27+)

    @available(iOS 14.0, *)
    @objc private func handleKeyboardDidConnect(_ notification: Notification) {
        guard let keyboard = notification.object as? GCKeyboard else { return }
        attachKeyboard(keyboard)
        emitEvent([
            "type": "keyboardConnected",
            "vendorName": keyboard.vendorName ?? "iOS Hardware Keyboard",
            "productCategory": keyboard.productCategory,
            "isIPega9116": isIPega9116Name(keyboard.vendorName),
            "timestamp": Date().timeIntervalSince1970 * 1000.0
        ])
    }

    @available(iOS 14.0, *)
    @objc private func handleKeyboardDidDisconnect(_ notification: Notification) {
        let keyboard = notification.object as? GCKeyboard
        pressedKeyCodes.removeAll()
        activeModifiers = 0
        emitEvent([
            "type": "keyboardDisconnected",
            "vendorName": keyboard?.vendorName ?? "iOS Hardware Keyboard",
            "timestamp": Date().timeIntervalSince1970 * 1000.0
        ])
    }

    @available(iOS 14.0, *)
    private func attachKeyboard(_ keyboard: GCKeyboard) {
        keyboard.keyboardInput?.keyChangedHandler = { [weak self] _, _, keyCode, pressed in
            guard let self = self else { return }
            let hidCode = Int(keyCode.rawValue)
            if pressed {
                self.pressedKeyCodes.insert(hidCode)
            } else {
                self.pressedKeyCodes.remove(hidCode)
            }
            self.updateModifierMask(keyCode: keyCode, pressed: pressed)

            self.emitEvent([
                "type": "keyEvent",
                "hidUsage": hidCode,
                "keyLabel": Self.labelForHIDKeyCode(keyCode),
                "pressed": pressed,
                "modifiers": self.activeModifiers,
                "vendorName": keyboard.vendorName ?? "iOS Hardware Keyboard",
                "timestamp": Date().timeIntervalSince1970 * 1000.0
            ])
        }
    }

    @available(iOS 14.0, *)
    private func updateModifierMask(keyCode: GCKeyCode, pressed: Bool) {
        let bit: Int
        switch keyCode {
        case .leftShift, .rightShift:
            bit = 1 << 0
        case .leftControl, .rightControl:
            bit = 1 << 1
        case .leftAlt, .rightAlt:
            bit = 1 << 2
        case .leftGUI, .rightGUI:
            bit = 1 << 3
        default:
            return
        }
        if pressed {
            activeModifiers |= bit
        } else {
            activeModifiers &= ~bit
        }
    }

    // MARK: - GCMouse Handling (iOS 14–27+)

    @available(iOS 14.0, *)
    @objc private func handleMouseDidConnect(_ notification: Notification) {
        guard let mouse = notification.object as? GCMouse else { return }
        attachMouse(mouse)
        emitEvent([
            "type": "mouseConnected",
            "vendorName": mouse.vendorName ?? "iOS HID Mouse",
            "productCategory": mouse.productCategory,
            "isIPega9116": isIPega9116Name(mouse.vendorName),
            "timestamp": Date().timeIntervalSince1970 * 1000.0
        ])
    }

    @available(iOS 14.0, *)
    @objc private func handleMouseDidDisconnect(_ notification: Notification) {
        let mouse = notification.object as? GCMouse
        emitEvent([
            "type": "mouseDisconnected",
            "vendorName": mouse?.vendorName ?? "iOS HID Mouse",
            "timestamp": Date().timeIntervalSince1970 * 1000.0
        ])
    }

    @available(iOS 14.0, *)
    private func attachMouse(_ mouse: GCMouse) {
        guard let input = mouse.mouseInput else { return }
        let vendor = mouse.vendorName ?? "iOS HID Mouse"

        // Raw high-frequency relative delta X / Y for FPS aim & cursor emulation
        input.mouseMovedHandler = { [weak self] _, deltaX, deltaY in
            guard let self = self else { return }
            let scaledX = Double(deltaX) * self.mouseSensitivity
            let scaledY = Double(deltaY) * self.mouseSensitivity
            self.emitEvent([
                "type": "mouseMove",
                "deltaX": scaledX,
                "deltaY": scaledY,
                "rawDeltaX": Double(deltaX),
                "rawDeltaY": Double(deltaY),
                "pointerLocked": self.pointerLocked,
                "vendorName": vendor,
                "timestamp": Date().timeIntervalSince1970 * 1000.0
            ])
        }

        // Scroll wheel (vertical + horizontal)
        input.scroll.valueChangedHandler = { [weak self] _, xValue, yValue in
            self?.emitEvent([
                "type": "mouseScroll",
                "scrollX": Double(xValue),
                "scrollY": Double(yValue),
                "vendorName": vendor,
                "timestamp": Date().timeIntervalSince1970 * 1000.0
            ])
        }

        // Primary (Left) button
        input.leftButton.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitMouseButton(button: "left", buttonIndex: 0, pressed: pressed, value: value, vendor: vendor)
        }

        // Secondary (Right) button
        input.rightButton?.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitMouseButton(button: "right", buttonIndex: 1, pressed: pressed, value: value, vendor: vendor)
        }

        // Middle (Scroll Click) button
        input.middleButton?.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitMouseButton(button: "middle", buttonIndex: 2, pressed: pressed, value: value, vendor: vendor)
        }

        // Side / Auxiliary mouse buttons (Mouse 4, Mouse 5, ...)
        if let auxButtons = input.auxiliaryButtons {
            for (idx, btn) in auxButtons.enumerated() {
                let buttonIndex = 3 + idx
                let buttonName = "side_\(idx + 1)"
                btn.pressedChangedHandler = { [weak self] _, value, pressed in
                    self?.emitMouseButton(
                        button: buttonName,
                        buttonIndex: buttonIndex,
                        pressed: pressed,
                        value: value,
                        vendor: vendor
                    )
                }
            }
        }
    }

    private func emitMouseButton(button: String, buttonIndex: Int, pressed: Bool, value: Float, vendor: String) {
        emitEvent([
            "type": "mouseButton",
            "button": button,
            "buttonIndex": buttonIndex,
            "pressed": pressed,
            "value": Double(value),
            "vendorName": vendor,
            "timestamp": Date().timeIntervalSince1970 * 1000.0
        ])
    }

    // MARK: - Indirect Pointer Hover Fallback (iPadOS / iOS 27 Pointer Control)

    private func attachIndirectHoverFallback() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let view = self.hostViewController?.view else { return }
            let hover = UIHoverGestureRecognizer(target: self, action: #selector(self.handleHover(_:)))
            view.addGestureRecognizer(hover)
            self.hoverRecognizer = hover
        }
    }

    @objc private func handleHover(_ recognizer: UIHoverGestureRecognizer) {
        guard let view = hostViewController?.view else { return }
        let loc = recognizer.location(in: view)
        let dx = loc.x - lastCursorPosition.x
        let dy = loc.y - lastCursorPosition.y
        lastCursorPosition = loc

        if recognizer.state == .began || recognizer.state == .changed {
            emitEvent([
                "type": "pointerHover",
                "x": Double(loc.x),
                "y": Double(loc.y),
                "deltaX": Double(dx),
                "deltaY": Double(dy),
                "timestamp": Date().timeIntervalSince1970 * 1000.0
            ])
        }
    }

    // MARK: - FlutterStreamHandler

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    private func emitEvent(_ payload: [String: Any]) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?(payload)
        }
    }

    // MARK: - USB HID KeyCode Label Mapping

    @available(iOS 14.0, *)
    static func labelForHIDKeyCode(_ code: GCKeyCode) -> String {
        switch code {
        case .keyA: return "A"
        case .keyB: return "B"
        case .keyC: return "C"
        case .keyD: return "D"
        case .keyE: return "E"
        case .keyF: return "F"
        case .keyG: return "G"
        case .keyH: return "H"
        case .keyI: return "I"
        case .keyJ: return "J"
        case .keyK: return "K"
        case .keyL: return "L"
        case .keyM: return "M"
        case .keyN: return "N"
        case .keyO: return "O"
        case .keyP: return "P"
        case .keyQ: return "Q"
        case .keyR: return "R"
        case .keyS: return "S"
        case .keyT: return "T"
        case .keyU: return "U"
        case .keyV: return "V"
        case .keyW: return "W"
        case .keyX: return "X"
        case .keyY: return "Y"
        case .keyZ: return "Z"
        case .one: return "1"
        case .two: return "2"
        case .three: return "3"
        case .four: return "4"
        case .five: return "5"
        case .six: return "6"
        case .seven: return "7"
        case .eight: return "8"
        case .nine: return "9"
        case .zero: return "0"
        case .returnOrEnter: return "ENTER"
        case .escape: return "ESC"
        case .deleteOrBackspace: return "BACKSPACE"
        case .tab: return "TAB"
        case .spacebar: return "SPACE"
        case .leftShift: return "LSHIFT"
        case .rightShift: return "RSHIFT"
        case .leftControl: return "LCTRL"
        case .rightControl: return "RCTRL"
        case .leftAlt: return "LALT"
        case .rightAlt: return "RALT"
        case .leftGUI: return "CMD"
        case .rightGUI: return "RCMD"
        case .capsLock: return "CAPS"
        case .upArrow: return "UP"
        case .downArrow: return "DOWN"
        case .leftArrow: return "LEFT"
        case .rightArrow: return "RIGHT"
        case .F1: return "F1"
        case .F2: return "F2"
        case .F3: return "F3"
        case .F4: return "F4"
        case .F5: return "F5"
        case .F6: return "F6"
        case .F7: return "F7"
        case .F8: return "F8"
        case .F9: return "F9"
        case .F10: return "F10"
        case .F11: return "F11"
        case .F12: return "F12"
        case .graveAccentAndTilde: return "`"
        case .hyphen: return "-"
        case .equalSign: return "="
        case .openBracket: return "["
        case .closeBracket: return "]"
        default: return "HID_\(code.rawValue)"
        }
    }
}
