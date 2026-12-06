import UIKit
import Flutter

/// Custom FlutterViewController supporting iOS 27 pointer lock (FPS mouse capture)
/// and indirect hover/pointer events for mouse & keyboard recognition.
@objc class GeekgamerViewController: FlutterViewController {
    var pointerLockRequested: Bool = false {
        didSet {
            if #available(iOS 14.0, *) {
                setNeedsUpdateOfPrefersPointerLocked()
            }
        }
    }

    @available(iOS 14.0, *)
    override var prefersPointerLocked: Bool {
        return pointerLockRequested
    }

    override var keyCommands: [UIKeyCommand]? {
        // Allow GCKeyboard to receive raw key events without system shortcut swallowing
        return []
    }
}

@main
@objc class AppDelegate: FlutterAppDelegate {
    private var ios27InputManager: IOS27MouseKeyboardManager?
    private var gamepadController: GamepadController?
    private var otaBridge: GeekOTABridge?
    private var logPlugin: LogPlugin?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GeneratedPluginRegistrant.register(with: self)

        if let flutterVC = window?.rootViewController as? FlutterViewController {
            let messenger = flutterVC.binaryMessenger

            // 1. iOS 27 Native Mouse & Keyboard Input Engine (GCMouse + GCKeyboard + Hover/PointerLock)
            let inputManager = IOS27MouseKeyboardManager(
                messenger: messenger,
                hostViewController: flutterVC
            )
            inputManager.startObserving()
            self.ios27InputManager = inputManager

            // 2. Native GameController Manager (MFi / DualSense / Xbox / iPega PG-9116 HID)
            let gpController = GamepadController(messenger: messenger)
            gpController.startObserving()
            self.gamepadController = gpController

            // 3. Native BLE OTA Firmware Update Bridge (JieLi / Zikway / iPega PG-9116)
            let ota = GeekOTABridge(messenger: messenger)
            self.otaBridge = ota

            // 4. Native Rotating AppLogger Plugin
            let logger = LogPlugin(messenger: messenger)
            self.logPlugin = logger
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    override func applicationWillTerminate(_ application: UIApplication) {
        ios27InputManager?.stopObserving()
        gamepadController?.stopObserving()
        super.applicationWillTerminate(application)
    }
}
