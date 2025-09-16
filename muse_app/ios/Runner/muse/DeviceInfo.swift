import Foundation

/// Represents a Muse EEG device discovered or connected via Bluetooth.
/// 
/// This model encapsulates all information about a Muse device including its
/// identity, connection state, signal strength, and optional metadata like firmware
/// version and battery level. It provides serialization methods for platform channel
/// communication and includes connection timestamps for session tracking.
public class DeviceInfo {
    let id: String
    let name: String
    let address: String
    let isConnected: Bool
    let connectionState: String
    let rssi: Int32
    let model: String?
    let firmwareVersion: String?
    let batteryLevel: Int?
    let lastSeen: Int64
    let isPaired: Bool?
    
    init(
        id: String,
        name: String,
        address: String,
        isConnected: Bool,
        connectionState: String,
        rssi: Int32,
        model: String?,
        firmwareVersion: String?,
        batteryLevel: Int?,
        lastSeen: Int64,
        isPaired: Bool?
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.isConnected = isConnected
        self.connectionState = connectionState
        self.rssi = rssi
        self.model = model
        self.firmwareVersion = firmwareVersion
        self.batteryLevel = batteryLevel
        self.lastSeen = lastSeen
        self.isPaired = isPaired
    }
    
    /// Converts DeviceInfo to a map for Flutter communication
    func toMap() -> [String: Any] {
        var map: [String: Any] = [
            "id": id,
            "name": name,
            "address": address,
            "isConnected": isConnected,
            "connectionState": connectionState,
            "rssi": rssi,
            "lastSeen": lastSeen
        ]
        
        if let model = model {
            map["model"] = model
        }
        
        if let firmwareVersion = firmwareVersion {
            map["firmwareVersion"] = firmwareVersion
        }
        
        if let batteryLevel = batteryLevel {
            map["batteryLevel"] = batteryLevel
        }
        
        if let isPaired = isPaired {
            map["isPaired"] = isPaired
        }
        
        return map
    }
}
