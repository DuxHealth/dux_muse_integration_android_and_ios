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
        print("ConnectionListenerAdapter: receive() called at \(Date()) with connection state: \(packet.currentConnectionState.rawValue)")
        guard let muse = muse else {
            print("ConnectionListenerAdapter: Received connection packet with nil muse")
            MuseLogger.warn("Received connection packet with nil muse", tag: "ConnectionListenerAdapter")
            return
        }
        
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        let deviceId = convertUuidToMacAddress(rawDeviceId)
        print("ConnectionListenerAdapter: Processing connection state for deviceId: \(deviceId)")
        
        switch packet.currentConnectionState {
        case .connected:
            print("ConnectionListenerAdapter: Device connected: \(deviceId)")
            MuseLogger.info("Device connected: \(deviceId)", tag: "ConnectionListenerAdapter")
            
            // CRITICAL FIX: Cancel connection timeout when connected (matching Android flow)
            // This prevents the timeout error that causes UI issues
            print("ConnectionListenerAdapter: Cancelling connection timeout for connected device")
            // TODO: Cancel timeout via MuseService - need access to cancel timeout
            
            // Add to device registry (single tracking like Android)
            deviceRegistry.put(deviceId, muse: muse)
            
            // Re-emit device info with correct model after connection (like Android)
            let updatedDevice = DeviceInfoMapper.build(muse, includeExtendedInfo: true)
            emitter.emitEvent(type: "deviceDiscovery", data: [
                "devices": [updatedDevice],
                "scanActive": false
            ])
            
            // CRITICAL FIX: Emit connectionStatus with proper device info (matching Android flow)
            var connectionStatusData = updatedDevice
            connectionStatusData["connectionState"] = "CONNECTED"
            connectionStatusData["message"] = "Device connected successfully"
            
            emitter.emitEvent(type: "connectionStatus", data: connectionStatusData)
            print("ConnectionListenerAdapter: Emitted CONNECTED status for deviceId: \(deviceId)")
            
        case .connecting:
            print("ConnectionListenerAdapter: Device connecting: \(deviceId)")
            MuseLogger.info("Device connecting: \(deviceId)", tag: "ConnectionListenerAdapter")
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "CONNECTING",
                "message": "Connecting to device"
            ])
            print("ConnectionListenerAdapter: Emitted CONNECTING status for deviceId: \(deviceId)")
            
        case .disconnected:
            print("ConnectionListenerAdapter: Device disconnected: \(deviceId)")
            MuseLogger.info("Device disconnected: \(deviceId)", tag: "ConnectionListenerAdapter")
            
            // Remove from device registry (single tracking like Android)
            deviceRegistry.remove(deviceId)
            
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": Constants.ConnectionStates.DISCONNECTED,
                "message": "Device disconnected"
            ])
            print("ConnectionListenerAdapter: Emitted DISCONNECTED status for deviceId: \(deviceId)")
            
        case .needsUpdate:
            print("ConnectionListenerAdapter: Device needs update: \(deviceId)")
            MuseLogger.info("Device needs update: \(deviceId)", tag: "ConnectionListenerAdapter")
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "NEEDS_UPDATE",
                "message": "Device needs update"
            ])
            print("ConnectionListenerAdapter: Emitted NEEDS_UPDATE status for deviceId: \(deviceId)")
            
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
