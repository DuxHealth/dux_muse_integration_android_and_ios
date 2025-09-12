import Foundation

/// Strongly typed event definitions for Muse app events
enum AppEvent {
    case deviceDiscovery(devices: [DeviceInfo], scanActive: Bool)
    case scanStatus(status: String, message: String)
    case connectionStatus(id: String, connectionState: String)
    case dataPacket(deviceId: String, type: String, payload: [String: Any], appTimestamp: Int64)
    case connectionError(code: String, message: String, deviceId: String?, operation: String?, timestamp: Int64)
    case scanError(code: String, message: String, timestamp: Int64)
    case discoveryError(code: String, message: String, timestamp: Int64)
    
    var type: String {
        switch self {
        case .deviceDiscovery:
            return "deviceDiscovery"
        case .scanStatus:
            return "scanStatus"
        case .connectionStatus:
            return "connectionStatus"
        case .dataPacket:
            return "dataPacket"
        case .connectionError:
            return "connectionError"
        case .scanError:
            return "scanError"
        case .discoveryError:
            return "discoveryError"
        }
    }
    
    var data: [String: Any] {
        switch self {
        case .deviceDiscovery(let devices, let scanActive):
            return [
                "devices": devices.map { $0.toMap() },
                "scanActive": scanActive
            ]
        case .scanStatus(let status, let message):
            return [
                "status": status,
                "message": message
            ]
        case .connectionStatus(let id, let connectionState):
            return [
                "id": id,
                "connectionState": connectionState
            ]
        case .dataPacket(let deviceId, let type, let payload, let appTimestamp):
            return [
                "deviceId": deviceId,
                "type": type,
                "payload": payload,
                "app_timestamp": appTimestamp
            ]
        case .connectionError(let code, let message, let deviceId, let operation, let timestamp):
            var data: [String: Any] = [
                "code": code,
                "message": message,
                "timestamp": timestamp
            ]
            if let deviceId = deviceId {
                data["deviceId"] = deviceId
            }
            if let operation = operation {
                data["operation"] = operation
            }
            return data
        case .scanError(let code, let message, let timestamp):
            return [
                "code": code,
                "message": message,
                "timestamp": timestamp
            ]
        case .discoveryError(let code, let message, let timestamp):
            return [
                "code": code,
                "message": message,
                "timestamp": timestamp
            ]
        }
    }
}

/// Device information structure
struct DeviceInfo {
    let id: String
    let name: String
    let address: String
    let isConnected: Bool
    let connectionState: String
    let rssi: Int32
    let model: String
    let firmwareVersion: String
    let batteryLevel: Int32
    let lastSeen: Int64
    let isPaired: Bool
    
    func toMap() -> [String: Any] {
        return [
            "id": id,
            "name": name,
            "address": address,
            "isConnected": isConnected,
            "connectionState": connectionState,
            "rssi": rssi,
            "model": model,
            "firmwareVersion": firmwareVersion,
            "batteryLevel": batteryLevel,
            "lastSeen": lastSeen,
            "isPaired": isPaired
        ]
    }
}
