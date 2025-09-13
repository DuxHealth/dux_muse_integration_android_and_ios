import Foundation

/// Adapter class implementing Muse SDK data listener protocol
class DataListenerAdapter: NSObject, IXNMuseDataListener {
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
    
    func receive(_ packet: IXNMuseDataPacket?, muse: IXNMuse?) {
        guard let packet = packet, let muse = muse else {
            MuseLogger.warn("Received data packet with nil packet or muse", tag: "DataListenerAdapter")
            return
        }
        
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        let deviceId = convertUuidToMacAddress(rawDeviceId)
        let packetType = packet.packetType()
        
        // Create payload based on packet type
        var payload: [String: Any] = [:]
        
        switch packetType {
        case IXNMuseDataPacketType.eeg:
            payload = createEegPayload(from: packet)
        case IXNMuseDataPacketType.ppg:
            payload = createPpgPayload(from: packet)
        case IXNMuseDataPacketType.battery:
            payload = createBatteryPayload(from: packet)
        case IXNMuseDataPacketType.isPpgGood:
            payload = createPpgQualityPayload(from: packet)
        case IXNMuseDataPacketType.isHeartGood:
            payload = createHeartQualityPayload(from: packet)
        case IXNMuseDataPacketType.artifacts:
            // Artifacts are handled by receiveMuseArtifactPacket method
            return
        default:
            // For now, just log unsupported packet types
            MuseLogger.warn("Unsupported packet type: \(packetType)", tag: "DataListenerAdapter")
            return
        }
        
        // Emit data packet event
        emitter.emitEvent(type: "dataPacket", data: [
            "deviceId": deviceId,
            "type": mapPacketTypeToEventType(packetType),
            "payload": payload,
            "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000) // milliseconds
        ])
    }
    
    func receive(_ packet: IXNMuseArtifactPacket?, muse: IXNMuse?) {
        guard let packet = packet, let muse = muse else {
            MuseLogger.warn("Received artifact packet with nil packet or muse", tag: "DataListenerAdapter")
            return
        }
        
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        let deviceId = convertUuidToMacAddress(rawDeviceId)
        
        let payload = createArtifactsPayload(from: packet)
        
        // Emit data packet event
        emitter.emitEvent(type: "dataPacket", data: [
            "deviceId": deviceId,
            "type": "ARTIFACTS",
            "payload": payload,
            "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000) // milliseconds
        ])
    }
    
    // MARK: - Payload Creation
    
    private func createEegPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get EEG values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Double] = [
                "EEG1": values.count > 0 ? values[0].doubleValue : 0.0,
                "EEG2": values.count > 1 ? values[1].doubleValue : 0.0,
                "EEG3": values.count > 2 ? values[2].doubleValue : 0.0,
                "EEG4": values.count > 3 ? values[3].doubleValue : 0.0
            ]
            
            // Add AUX channels based on device model
            // MS_03 has AUX1-4, others have AUX_LEFT/RIGHT
            if values.count > 7 {
                // MS_03 model with AUX1-4
                channels["AUX1"] = values.count > 4 ? values[4].doubleValue : 0.0
                channels["AUX2"] = values.count > 5 ? values[5].doubleValue : 0.0
                channels["AUX3"] = values.count > 6 ? values[6].doubleValue : 0.0
                channels["AUX4"] = values.count > 7 ? values[7].doubleValue : 0.0
            } else if values.count > 5 {
                // Other models with AUX_LEFT/RIGHT
                channels["AUX_LEFT"] = values.count > 4 ? values[4].doubleValue : 0.0
                channels["AUX_RIGHT"] = values.count > 5 ? values[5].doubleValue : 0.0
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createPpgPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get PPG values (AMBIENT, IR, RED)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "AMBIENT": values.count > 0 ? values[0].doubleValue : 0.0,
                "IR": values.count > 1 ? values[1].doubleValue : 0.0,
                "RED": values.count > 2 ? values[2].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createBatteryPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get battery level
        if let values = packet.values() as? [NSNumber], values.count > 0 {
            payload["battery_level"] = values[0].doubleValue
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createArtifactsPayload(from packet: IXNMuseArtifactPacket) -> [String: Any] {
        return [
            "headbandOn": packet.headbandOn,
            "blink": packet.blink,
            "jawClench": packet.jawClench,
            "timestamp": packet.timestamp()
        ]
    }
    
    private func createPpgQualityPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get PPG quality values (AMBIENT, IR, RED)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "AMBIENT": values.count > 0 ? values[0].boolValue : false,
                "IR": values.count > 1 ? values[1].boolValue : false,
                "RED": values.count > 2 ? values[2].boolValue : false
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createHeartQualityPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get heart quality value
        if let values = packet.values() as? [NSNumber], values.count > 0 {
            payload["channels"] = [
                "HEART": values[0].boolValue
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    /// Maps Muse SDK packet types to our event types
    private func mapPacketTypeToEventType(_ packetType: IXNMuseDataPacketType) -> String {
        switch packetType {
        case IXNMuseDataPacketType.eeg:
            return "EEG"
        case IXNMuseDataPacketType.ppg:
            return "PPG"
        case IXNMuseDataPacketType.battery:
            return "BATTERY"
        case IXNMuseDataPacketType.isPpgGood:
            return "IS_PPG_GOOD"
        case IXNMuseDataPacketType.isHeartGood:
            return "IS_HEART_GOOD"
        case IXNMuseDataPacketType.artifacts:
            return "ARTIFACTS"
        default:
            return "UNKNOWN"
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
