import Foundation

/**
 * Sealed interface representing all possible events that can be emitted from the native side to Flutter.
 * Provides type-safe event handling with structured data for different event types.
 */
public protocol AppEvent {}

/**
 * Event representing the current permission status.
 */
public struct PermissionStatus: AppEvent {
    public let allGranted: Bool
    public let permissions: [String: Bool]
    
    public init(allGranted: Bool, permissions: [String: Bool]) {
        self.allGranted = allGranted
        self.permissions = permissions
    }
}

/**
 * Event representing the status of device scanning operations.
 */
public struct ScanStatus: AppEvent {
    public let status: String
    public let message: String
    public let timestamp: Int64
    
    public init(status: String, message: String, timestamp: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        self.status = status
        self.message = message
        self.timestamp = timestamp
    }
}

/**
 * Event representing the discovery of available Muse devices.
 */
public struct DeviceDiscovery: AppEvent {
    public let devices: [[String: Any]]
    public let totalCount: Int
    public let scanActive: Bool
    public let timestamp: Int64
    
    public init(devices: [[String: Any]], totalCount: Int, scanActive: Bool, timestamp: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        self.devices = devices
        self.totalCount = totalCount
        self.scanActive = scanActive
        self.timestamp = timestamp
    }
}

/**
 * Event representing the connection status change of a Muse device.
 */
public struct ConnectionStatus: AppEvent {
    public let deviceInfo: [String: Any]
    
    public init(deviceInfo: [String: Any]) {
        self.deviceInfo = deviceInfo
    }
}

/**
 * Event representing an error that occurred during Muse operations.
 */
public struct Error: AppEvent {
    public let type: String
    public let error: String
    public let details: String?
    public let deviceId: String?
    
    public init(type: String, error: String, details: String? = nil, deviceId: String? = nil) {
        self.type = type
        self.error = error
        self.details = details
        self.deviceId = deviceId
    }
}

/**
 * Event representing a data packet received from a Muse device.
 */
public struct DataPacket: AppEvent {
    public let deviceId: String
    public let type: String
    public let payload: [String: Any]
    public let timestamp: Int64
    
    public init(deviceId: String, type: String, payload: [String: Any], timestamp: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        self.deviceId = deviceId
        self.type = type
        self.payload = payload
        self.timestamp = timestamp
    }
}