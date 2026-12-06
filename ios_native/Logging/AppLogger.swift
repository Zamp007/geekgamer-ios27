import Foundation
import Flutter

/// Thread-safe native log plugin reconstructed from `_TtC6Runner9AppLogger` and `_TtC6Runner9LogPlugin`.
@objc final class LogPlugin: NSObject {
    static let channelName = "com.geekwon.geekgamer.AppLogger"

    private let channel: FlutterMethodChannel
    private let queue = DispatchQueue(label: "com.geekwon.geekgamer.logger", qos: .utility)
    private let enabledLock = NSLock()
    private var enabledValue: Bool = true
    private let logDir: URL

    init(messenger: FlutterBinaryMessenger) {
        self.channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.logDir = docs.appendingPathComponent("geekgamer_logs", isDirectory: true)
        super.init()

        try? FileManager.default.createDirectory(at: logDir, withIntermediateDirectories: true)
        channel.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result: result)
        }
    }

    private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "setEnabled":
            let enabled = (call.arguments as? [String: Any])?["enabled"] as? Bool ?? true
            enabledLock.lock()
            enabledValue = enabled
            enabledLock.unlock()
            result(enabled)

        case "write":
            let args = call.arguments as? [String: Any]
            let level = args?["level"] as? String ?? "INFO"
            let message = args?["message"] as? String ?? ""
            writeLog(level: level, message: message)
            result(true)

        case "getLogDirectory":
            result(logDir.path)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func writeLog(level: String, message: String) {
        enabledLock.lock()
        let enabled = enabledValue
        enabledLock.unlock()
        guard enabled else { return }

        let line = "[\(ISO8601DateFormatter().string(from: Date()))] [\(level)] \(message)\n"
        queue.async { [logDir] in
            let fileURL = logDir.appendingPathComponent("geekgamer.log")
            if let data = line.data(using: .utf8) {
                if FileManager.default.fileExists(atPath: fileURL.path),
                   let handle = try? FileHandle(forWritingTo: fileURL) {
                    handle.seekToEndOfFile()
                    handle.write(data)
                    handle.closeFile()
                } else {
                    try? data.write(to: fileURL)
                }
            }
        }
    }
}
