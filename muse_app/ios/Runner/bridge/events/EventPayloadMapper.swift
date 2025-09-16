import Foundation

/// Maps typed events to the exact Dart payload shapes consumed by the Flutter app
public class EventPayloadMapper {
    
    /// Maps an AppEvent to the Flutter payload format
    static func mapToFlutterPayload(_ event: AppEvent) -> [String: Any] {
        switch event {
        case let permissionStatus as PermissionStatus:
            return [
                "type": "permissionStatus",
                "data": [
                    "allGranted": permissionStatus.allGranted,
                    "permissions": permissionStatus.permissions
                ]
            ]
        case let scanStatus as ScanStatus:
            return [
                "type": "scanStatus",
                "data": [
                    "status": scanStatus.status,
                    "message": scanStatus.message,
                    "timestamp": scanStatus.timestamp
                ]
            ]
        case let deviceDiscovery as DeviceDiscovery:
            return [
                "type": "deviceDiscovery",
                "data": [
                    "devices": deviceDiscovery.devices,
                    "totalCount": deviceDiscovery.totalCount,
                    "scanActive": deviceDiscovery.scanActive,
                    "timestamp": deviceDiscovery.timestamp
                ]
            ]
        case let connectionStatus as ConnectionStatus:
            return [
                "type": "connectionStatus",
                "data": connectionStatus.deviceInfo
            ]
        case let error as Error:
            return [
                "type": "error",
                "data": [
                    "type": error.type,
                    "error": error.error,
                    "details": error.details as Any,
                    "deviceId": error.deviceId as Any
                ]
            ]
        case let dataPacket as DataPacket:
            return [
                "type": "dataPacket",
                "data": [
                    "deviceId": dataPacket.deviceId,
                    "type": dataPacket.type,
                    "payload": dataPacket.payload,
                    "timestamp": dataPacket.timestamp
                ]
            ]
        default:
            return [
                "type": "unknown",
                "data": [:]
            ]
        }
    }
    
    /// Maps device discovery data to Flutter format
    static func mapDeviceDiscovery(devices: [DeviceInfo], scanActive: Bool) -> [String: Any] {
        return mapToFlutterPayload(DeviceDiscovery(
            devices: devices.map { $0.toMap() },
            totalCount: devices.count,
            scanActive: scanActive
        ))
    }
    
    /// Maps scan status to Flutter format
    static func mapScanStatus(status: String, message: String) -> [String: Any] {
        return mapToFlutterPayload(ScanStatus(status: status, message: message))
    }
    
    /// Maps connection status to Flutter format
    static func mapConnectionStatus(deviceInfo: [String: Any]) -> [String: Any] {
        return mapToFlutterPayload(ConnectionStatus(deviceInfo: deviceInfo))
    }
    
    /// Maps error to Flutter format
    static func mapError(type: String, error: String, details: String? = nil, deviceId: String? = nil) -> [String: Any] {
        return mapToFlutterPayload(Error(type: type, error: error, details: details, deviceId: deviceId))
    }
    
    /// Maps data packet to Flutter format
    static func mapDataPacket(deviceId: String, type: String, payload: [String: Any], timestamp: Int64? = nil) -> [String: Any] {
        return mapToFlutterPayload(DataPacket(
            deviceId: deviceId,
            type: type,
            payload: payload,
            timestamp: timestamp ?? Int64(Date().timeIntervalSince1970 * 1000)
        ))
    }
}