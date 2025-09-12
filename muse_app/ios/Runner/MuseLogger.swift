import Foundation
import os.log

/**
 * Centralized logging utility for the Muse iOS app
 * Provides structured logging with consistent formatting and conditional logging
 * Mirrors the Android DuxMuseLogger functionality
 */
class MuseLogger {
    private static let defaultTag = "MuseApp"
    
    /**
     * Log levels corresponding to iOS os_log levels.
     */
    enum Level: Int, CaseIterable {
        case verbose = 0
        case debug = 1
        case info = 2
        case warn = 3
        case error = 4
        
        var osLogType: OSLogType {
            switch self {
            case .verbose: return .debug
            case .debug: return .debug
            case .info: return .info
            case .warn: return .default
            case .error: return .error
            }
        }
        
        var emoji: String {
            switch self {
            case .verbose: return "🔍"
            case .debug: return "🐛"
            case .info: return "💡"
            case .warn: return "⚠️"
            case .error: return "❌"
            }
        }
    }
    
    // Current log level (configurable for production)
    static var currentLevel: Level = .debug
    
    /**
     * Adds timestamp to log message.
     */
    private static func withTimestamp(_ message: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        let timestamp = formatter.string(from: Date())
        return "[\(timestamp)] \(message)"
    }
    
    /**
     * Logs a verbose message.
     */
    static func verbose(_ message: String, tag: String = defaultTag, file: String = #file, function: String = #function, line: Int = #line) {
        log(level: .verbose, message: message, tag: tag, file: file, function: function, line: line)
    }
    
    /**
     * Logs a debug message.
     */
    static func debug(_ message: String, tag: String = defaultTag, file: String = #file, function: String = #function, line: Int = #line) {
        log(level: .debug, message: message, tag: tag, file: file, function: function, line: line)
    }
    
    /**
     * Logs an info message.
     */
    static func info(_ message: String, tag: String = defaultTag, file: String = #file, function: String = #function, line: Int = #line) {
        log(level: .info, message: message, tag: tag, file: file, function: function, line: line)
    }
    
    /**
     * Logs a warning message.
     */
    static func warn(_ message: String, tag: String = defaultTag, file: String = #file, function: String = #function, line: Int = #line) {
        log(level: .warn, message: message, tag: tag, file: file, function: function, line: line)
    }
    
    /**
     * Logs an error message.
     */
    static func error(_ message: String, tag: String = defaultTag, file: String = #file, function: String = #function, line: Int = #line) {
        log(level: .error, message: message, tag: tag, file: file, function: function, line: line)
    }
    
    /**
     * Logs platform channel method calls.
     */
    static func platformCall(_ method: String, parameters: [String: Any]? = nil) {
        let paramStr = parameters?.map { "\($0.key): \($0.value)" }.joined(separator: ", ") ?? ""
        let message = paramStr.isEmpty ? "Platform Call: \(method)" : "Platform Call: \(method) with \(paramStr)"
        info(message, tag: "PlatformChannel")
    }
    
    /**
     * Logs platform channel responses.
     */
    static func platformResponse(_ method: String, result: Any?, success: Bool = true) {
        let message = "Platform Response: \(method) -> \(result ?? "nil")"
        if success {
            info(message, tag: "PlatformChannel")
        } else {
            error(message, tag: "PlatformChannel")
        }
    }
    
    /**
     * Logs Muse SDK events.
     */
    static func museEvent(_ event: String, details: String? = nil) {
        let message = "Muse Event: \(event)\(details != nil ? " - \(details!)" : "")"
        info(message, tag: "MuseSDK")
    }
    
    /**
     * Logs permission events.
     */
    static func permission(_ message: String, granted: Bool? = nil) {
        let status = granted != nil ? (granted! ? " [GRANTED]" : " [DENIED]") : ""
        info("Permission: \(message)\(status)", tag: "Permissions")
    }
    
    /**
     * Logs data packet emissions (matching Android behavior).
     */
    static func dataPacket(_ type: String, deviceId: String, payloadKeys: [String]? = nil, sampleValues: [Double]? = nil) {
        var message = "📊 Emitting data packet: \(type) for device \(deviceId)"
        if let keys = payloadKeys {
            message += "\n📊 Payload keys: \(keys.joined(separator: ", "))"
        }
        if let samples = sampleValues, !samples.isEmpty {
            message += "\n📊 Sample values: \(Array(samples.prefix(5)))"
        }
        info(message, tag: "DataPacket")
    }
    
    /**
     * Logs packet reception (matching Android behavior).
     */
    static func packetReceived(_ type: String, deviceId: String) {
        info("📡 Received data packet: \(type) from device \(deviceId)", tag: "DataPacket")
    }
    
    /**
     * Logs artifact packet reception (matching Android behavior).
     */
    static func artifactPacketReceived(_ deviceId: String) {
        info("📡 Received artifact packet from device \(deviceId)", tag: "DataPacket")
    }
    
    /**
     * Core logging method that handles the actual logging.
     */
    private static func log(level: Level, message: String, tag: String, file: String, function: String, line: Int) {
        guard shouldLog(level: level) else { return }
        
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let logMessage = "\(level.emoji) \(withTimestamp(message))"
        let fullMessage = "\(logMessage)\n├─ \(tag) | \(fileName):\(line) | \(function)"
        
        // Use os_log for system-level logging
        let osLog = OSLog(subsystem: Bundle.main.bundleIdentifier ?? "com.example.muse_app", category: tag)
        os_log(level.osLogType, log: osLog, "%{public}@", fullMessage)
        
        // Also print to console for Flutter debugging
        print(fullMessage)
    }
    
    /**
     * Checks if we should log at the specified level.
     */
    private static func shouldLog(level: Level) -> Bool {
        return level.rawValue >= currentLevel.rawValue
    }
}
