import Foundation
import Foundation

/// Adapter class implementing Muse SDK connection listener protocol
class ConnectionListenerAdapter: NSObject, IXNMuseConnectionListener {
    private let museService: MuseService
    private let deviceRegistry: DeviceRegistry
    private let deviceInfoMapper: DeviceInfoMapper
    private let emitter: EventEmitter
    
    init(museService: MuseService, deviceRegistry: DeviceRegistry, deviceInfoMapper: DeviceInfoMapper, emitter: EventEmitter) {
        self.museService = museService
        self.deviceRegistry = deviceRegistry
        self.deviceInfoMapper = deviceInfoMapper
        self.emitter = emitter
        super.init()
    }
    
    func receive(_ packet: IXNMuseConnectionPacket, muse: IXNMuse?) {
        guard let muse = muse else {
            MuseLogger.warn("Received connection packet with nil muse", tag: "ConnectionListenerAdapter")
            return
        }
        
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        let deviceId = convertUuidToMacAddress(rawDeviceId)
        
        switch packet.currentConnectionState {
        case .connected:
            MuseLogger.info("Device connected: \(deviceId)", tag: "ConnectionListenerAdapter")
            
            // Add to device registry (single tracking like Android)
            deviceRegistry.put(deviceId, muse: muse)
            
            // Re-emit device info with correct model after connection (like Android)
            let updatedDevice = DeviceInfoMapper.build(muse, includeExtendedInfo: true)
            emitter.emitEvent(type: "deviceDiscovery", data: [
                "devices": [updatedDevice],
                "scanActive": false
            ])
            
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "CONNECTED",
                "message": "Device connected successfully"
            ])
            
        case .connecting:
            MuseLogger.info("Device connecting: \(deviceId)", tag: "ConnectionListenerAdapter")
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "CONNECTING",
                "message": "Connecting to device"
            ])
            
        case .disconnected:
            MuseLogger.info("Device disconnected: \(deviceId)", tag: "ConnectionListenerAdapter")
            
            // Remove from device registry (single tracking like Android)
            deviceRegistry.remove(deviceId)
            
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": Constants.ConnectionStates.DISCONNECTED,
                "message": "Device disconnected"
            ])
            
        case .disconnecting:
            MuseLogger.info("Device disconnecting: \(deviceId)", tag: "ConnectionListenerAdapter")
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "DISCONNECTING",
                "message": "Disconnecting from device"
            ])
            
        @unknown default:
            MuseLogger.warn("Unknown connection state: \(packet.currentConnectionState.rawValue)", tag: "ConnectionListenerAdapter")
        }
    }
    
    /// Converts UUID from SDK to MAC address format
    private func convertUuidToMacAddress(_ uuid: String) -> String {
        // Remove hyphens and convert to MAC format
        let cleanUuid = uuid.replacingOccurrences(of: "-", with: "")
        let macAddress = String(cleanUuid.prefix(12))
        
        // Format as MAC address (XX:XX:XX:XX:XX:XX)
        var formatted = ""
        for (index, char) in macAddress.enumerated() {
            if index > 0 && index % 2 == 0 {
                formatted += ":"
            }
            formatted += String(char)
        }
        
        return formatted.uppercased()
    }
}
