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
        
        // Debug logging for all packet types
        MuseLogger.info("Received packet type: \(packetType.rawValue) for device: \(deviceId)", tag: "DataListenerAdapter")
        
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
        // Advanced/Derived Features - Band Powers
        case IXNMuseDataPacketType.alphaAbsolute:
            payload = createBandPowerPayload(from: packet, bandType: "ALPHA_ABSOLUTE")
        case IXNMuseDataPacketType.betaAbsolute:
            payload = createBandPowerPayload(from: packet, bandType: "BETA_ABSOLUTE")
        case IXNMuseDataPacketType.deltaAbsolute:
            payload = createBandPowerPayload(from: packet, bandType: "DELTA_ABSOLUTE")
        case IXNMuseDataPacketType.thetaAbsolute:
            payload = createBandPowerPayload(from: packet, bandType: "THETA_ABSOLUTE")
        case IXNMuseDataPacketType.gammaAbsolute:
            payload = createBandPowerPayload(from: packet, bandType: "GAMMA_ABSOLUTE")
        case IXNMuseDataPacketType.alphaRelative:
            payload = createBandPowerPayload(from: packet, bandType: "ALPHA_RELATIVE")
        case IXNMuseDataPacketType.betaRelative:
            payload = createBandPowerPayload(from: packet, bandType: "BETA_RELATIVE")
        case IXNMuseDataPacketType.deltaRelative:
            payload = createBandPowerPayload(from: packet, bandType: "DELTA_RELATIVE")
        case IXNMuseDataPacketType.thetaRelative:
            payload = createBandPowerPayload(from: packet, bandType: "THETA_RELATIVE")
        case IXNMuseDataPacketType.gammaRelative:
            payload = createBandPowerPayload(from: packet, bandType: "GAMMA_RELATIVE")
        case IXNMuseDataPacketType.alphaScore:
            payload = createBandPowerPayload(from: packet, bandType: "ALPHA_SCORE")
        case IXNMuseDataPacketType.betaScore:
            payload = createBandPowerPayload(from: packet, bandType: "BETA_SCORE")
        case IXNMuseDataPacketType.deltaScore:
            payload = createBandPowerPayload(from: packet, bandType: "DELTA_SCORE")
        case IXNMuseDataPacketType.thetaScore:
            payload = createBandPowerPayload(from: packet, bandType: "THETA_SCORE")
        case IXNMuseDataPacketType.gammaScore:
            payload = createBandPowerPayload(from: packet, bandType: "GAMMA_SCORE")
        // Advanced/Derived Features - Quality and Status
        case IXNMuseDataPacketType.isGood:
            payload = createEegQualityPayload(from: packet)
        case IXNMuseDataPacketType.hsiPrecision:
            payload = createHsiPrecisionPayload(from: packet)
        // Advanced/Derived Features - EEG Processing
        case IXNMuseDataPacketType.notchFilteredEeg:
            payload = createNotchFilteredEegPayload(from: packet)
        case IXNMuseDataPacketType.varianceEeg:
            payload = createVarianceEegPayload(from: packet)
        case IXNMuseDataPacketType.varianceNotchFilteredEeg:
            payload = createVarianceNotchFilteredEegPayload(from: packet)
        // Advanced/Derived Features - Quantization
        case IXNMuseDataPacketType.quantization:
            payload = createQuantizationPayload(from: packet)
        // Additional sensor data
        case IXNMuseDataPacketType.optics:
            payload = createOpticsPayload(from: packet)
        case IXNMuseDataPacketType.accelerometer:
            payload = createAccelerometerPayload(from: packet)
        case IXNMuseDataPacketType.gyro:
            payload = createGyroPayload(from: packet)
        case IXNMuseDataPacketType.magnetometer:
            payload = createMagnetometerPayload(from: packet)
        case IXNMuseDataPacketType.pressure:
            payload = createPressurePayload(from: packet)
        case IXNMuseDataPacketType.temperature:
            payload = createTemperaturePayload(from: packet)
        case IXNMuseDataPacketType.ultraViolet:
            payload = createUltraVioletPayload(from: packet)
        case IXNMuseDataPacketType.thermistor:
            payload = createThermistorPayload(from: packet)
        case IXNMuseDataPacketType.isThermistorGood:
            payload = createThermistorQualityPayload(from: packet)
        case IXNMuseDataPacketType.avgBodyTemperature:
            payload = createAvgBodyTemperaturePayload(from: packet)
        case IXNMuseDataPacketType.drlRef:
            payload = createDrlRefPayload(from: packet)
        case IXNMuseDataPacketType.cloudComputed:
            payload = createCloudComputedPayload(from: packet)
        default:
            // Log unsupported packet types for debugging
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
    
    // MARK: - Advanced/Derived Features Payload Creation
    
    private func createBandPowerPayload(from packet: IXNMuseDataPacket, bandType: String) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get band power values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Double] = [:]
            
            // Map values to EEG channels
            if values.count >= 4 {
                channels["EEG1"] = values[0].doubleValue
                channels["EEG2"] = values[1].doubleValue
                channels["EEG3"] = values[2].doubleValue
                channels["EEG4"] = values[3].doubleValue
            }
            
            // Add AUX channels if available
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
            payload["band_type"] = bandType
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createEegQualityPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get EEG quality values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Bool] = [:]
            
            if values.count >= 4 {
                channels["EEG1"] = values[0].boolValue
                channels["EEG2"] = values[1].boolValue
                channels["EEG3"] = values[2].boolValue
                channels["EEG4"] = values[3].boolValue
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createHsiPrecisionPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get HSI precision values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Int] = [:]
            
            if values.count >= 4 {
                channels["EEG1"] = values[0].intValue
                channels["EEG2"] = values[1].intValue
                channels["EEG3"] = values[2].intValue
                channels["EEG4"] = values[3].intValue
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createNotchFilteredEegPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get notch filtered EEG values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Double] = [:]
            
            if values.count >= 4 {
                channels["EEG1"] = values[0].doubleValue
                channels["EEG2"] = values[1].doubleValue
                channels["EEG3"] = values[2].doubleValue
                channels["EEG4"] = values[3].doubleValue
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createVarianceEegPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get EEG variance values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Double] = [:]
            
            if values.count >= 4 {
                channels["EEG1"] = values[0].doubleValue
                channels["EEG2"] = values[1].doubleValue
                channels["EEG3"] = values[2].doubleValue
                channels["EEG4"] = values[3].doubleValue
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createVarianceNotchFilteredEegPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get notch filtered EEG variance values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Double] = [:]
            
            if values.count >= 4 {
                channels["EEG1"] = values[0].doubleValue
                channels["EEG2"] = values[1].doubleValue
                channels["EEG3"] = values[2].doubleValue
                channels["EEG4"] = values[3].doubleValue
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createQuantizationPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get quantization values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Int] = [:]
            
            if values.count >= 4 {
                channels["EEG1"] = values[0].intValue
                channels["EEG2"] = values[1].intValue
                channels["EEG3"] = values[2].intValue
                channels["EEG4"] = values[3].intValue
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createOpticsPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get optics values (16 channels)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Double] = [:]
            
            for i in 0..<min(values.count, 16) {
                channels["OPTICS\(i + 1)"] = values[i].doubleValue
            }
            
            payload["channels"] = channels
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createAccelerometerPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get accelerometer values (3 axes: X, Y, Z)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "X": values.count > 0 ? values[0].doubleValue : 0.0,
                "Y": values.count > 1 ? values[1].doubleValue : 0.0,
                "Z": values.count > 2 ? values[2].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createGyroPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get gyro values (3 axes: X, Y, Z)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "X": values.count > 0 ? values[0].doubleValue : 0.0,
                "Y": values.count > 1 ? values[1].doubleValue : 0.0,
                "Z": values.count > 2 ? values[2].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createMagnetometerPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get magnetometer values (3 axes: X, Y, Z)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "X": values.count > 0 ? values[0].doubleValue : 0.0,
                "Y": values.count > 1 ? values[1].doubleValue : 0.0,
                "Z": values.count > 2 ? values[2].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createPressurePayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get pressure values (raw and averaged)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "raw": values.count > 0 ? values[0].doubleValue : 0.0,
                "averaged": values.count > 1 ? values[1].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createTemperaturePayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get temperature value
        if let values = packet.values() as? [NSNumber], values.count > 0 {
            payload["temperature"] = values[0].doubleValue
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createUltraVioletPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get UV values (UVA, UVB, and average)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "UVA": values.count > 0 ? values[0].doubleValue : 0.0,
                "UVB": values.count > 1 ? values[1].doubleValue : 0.0,
                "average": values.count > 2 ? values[2].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createThermistorPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get thermistor value
        if let values = packet.values() as? [NSNumber], values.count > 0 {
            payload["temperature"] = values[0].doubleValue
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createThermistorQualityPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get thermistor quality value
        if let values = packet.values() as? [NSNumber], values.count > 0 {
            payload["is_good"] = values[0].boolValue
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createAvgBodyTemperaturePayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get average body temperature value
        if let values = packet.values() as? [NSNumber], values.count > 0 {
            payload["temperature"] = values[0].doubleValue
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createDrlRefPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get DRL and REF values (2 channels)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "DRL": values.count > 0 ? values[0].doubleValue : 0.0,
                "REF": values.count > 1 ? values[1].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    private func createCloudComputedPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get cloud computed values (variable number of channels)
        if let values = packet.values() as? [NSNumber] {
            var channels: [String: Double] = [:]
            
            for i in 0..<values.count {
                channels["CHANNEL\(i + 1)"] = values[i].doubleValue
            }
            
            payload["channels"] = channels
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
        // Advanced/Derived Features - Band Powers
        case IXNMuseDataPacketType.alphaAbsolute:
            return "ALPHA_ABSOLUTE"
        case IXNMuseDataPacketType.betaAbsolute:
            return "BETA_ABSOLUTE"
        case IXNMuseDataPacketType.deltaAbsolute:
            return "DELTA_ABSOLUTE"
        case IXNMuseDataPacketType.thetaAbsolute:
            return "THETA_ABSOLUTE"
        case IXNMuseDataPacketType.gammaAbsolute:
            return "GAMMA_ABSOLUTE"
        case IXNMuseDataPacketType.alphaRelative:
            return "ALPHA_RELATIVE"
        case IXNMuseDataPacketType.betaRelative:
            return "BETA_RELATIVE"
        case IXNMuseDataPacketType.deltaRelative:
            return "DELTA_RELATIVE"
        case IXNMuseDataPacketType.thetaRelative:
            return "THETA_RELATIVE"
        case IXNMuseDataPacketType.gammaRelative:
            return "GAMMA_RELATIVE"
        case IXNMuseDataPacketType.alphaScore:
            return "ALPHA_SCORE"
        case IXNMuseDataPacketType.betaScore:
            return "BETA_SCORE"
        case IXNMuseDataPacketType.deltaScore:
            return "DELTA_SCORE"
        case IXNMuseDataPacketType.thetaScore:
            return "THETA_SCORE"
        case IXNMuseDataPacketType.gammaScore:
            return "GAMMA_SCORE"
        // Advanced/Derived Features - Quality and Status
        case IXNMuseDataPacketType.isGood:
            return "IS_GOOD"
        case IXNMuseDataPacketType.hsiPrecision:
            return "HSI_PRECISION"
        // Advanced/Derived Features - EEG Processing
        case IXNMuseDataPacketType.notchFilteredEeg:
            return "NOTCH_FILTERED_EEG"
        case IXNMuseDataPacketType.varianceEeg:
            return "VARIANCE_EEG"
        case IXNMuseDataPacketType.varianceNotchFilteredEeg:
            return "VARIANCE_NOTCH_FILTERED_EEG"
        // Advanced/Derived Features - Quantization
        case IXNMuseDataPacketType.quantization:
            return "QUANTIZATION"
        // Additional sensor data
        case IXNMuseDataPacketType.optics:
            return "OPTICS"
        case IXNMuseDataPacketType.accelerometer:
            return "ACCELEROMETER"
        case IXNMuseDataPacketType.gyro:
            return "GYRO"
        case IXNMuseDataPacketType.magnetometer:
            return "MAGNETOMETER"
        case IXNMuseDataPacketType.pressure:
            return "PRESSURE"
        case IXNMuseDataPacketType.temperature:
            return "TEMPERATURE"
        case IXNMuseDataPacketType.ultraViolet:
            return "ULTRA_VIOLET"
        case IXNMuseDataPacketType.thermistor:
            return "THERMISTOR"
        case IXNMuseDataPacketType.isThermistorGood:
            return "IS_THERMISTOR_GOOD"
        case IXNMuseDataPacketType.avgBodyTemperature:
            return "AVG_BODY_TEMPERATURE"
        case IXNMuseDataPacketType.drlRef:
            return "DRL_REF"
        case IXNMuseDataPacketType.cloudComputed:
            return "CLOUD_COMPUTED"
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
