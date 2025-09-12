import Foundation

/// Maps typed events to the exact Dart payload shapes consumed by the Flutter app
class EventPayloadMapper {
    
    /// Maps an AppEvent to the Flutter payload format
    static func mapToFlutterPayload(_ event: AppEvent) -> [String: Any] {
        return [
            "type": event.type,
            "data": event.data
        ]
    }
    
    /// Maps device discovery data to Flutter format
    static func mapDeviceDiscovery(devices: [DeviceInfo], scanActive: Bool) -> [String: Any] {
        return [
            "type": "deviceDiscovery",
            "data": [
                "devices": devices.map { $0.toMap() },
                "scanActive": scanActive
            ]
        ]
    }
    
    /// Maps scan status to Flutter format
    static func mapScanStatus(status: String, message: String) -> [String: Any] {
        return [
            "type": "scanStatus",
            "data": [
                "status": status,
                "message": message
            ]
        ]
    }
    
    /// Maps connection status to Flutter format
    static func mapConnectionStatus(id: String, connectionState: String) -> [String: Any] {
        return [
            "type": "connectionStatus",
            "data": [
                "id": id,
                "connectionState": connectionState
            ]
        ]
    }
    
    /// Maps data packet to Flutter format
    static func mapDataPacket(deviceId: String, type: String, payload: [String: Any], appTimestamp: Int64) -> [String: Any] {
        return [
            "type": "dataPacket",
            "data": [
                "deviceId": deviceId,
                "type": type,
                "payload": payload,
                "app_timestamp": appTimestamp
            ]
        ]
    }
    
    /// Maps error events to Flutter format
    static func mapError(type: String, code: String, message: String, deviceId: String? = nil, operation: String? = nil, timestamp: Int64) -> [String: Any] {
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
        
        return [
            "type": type,
            "data": data
        ]
    }
}
