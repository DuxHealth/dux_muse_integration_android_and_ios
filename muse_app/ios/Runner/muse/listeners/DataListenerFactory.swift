import Foundation

/// Type alias for data packet handlers.
///
/// - Parameters:
///   - deviceId: The ID of the device that sent the data
///   - type: The type of data packet
///   - payload: The data payload
typealias DataHandler = (String, IXNMuseDataPacketType, [String: Any]) -> Void

/// Type alias for connection state checkers.
///
/// - Parameter deviceId: The device ID to check
/// - Returns: true if the device is connected, false otherwise
typealias ConnectionStateChecker = (String) -> Bool

/// Factory object for creating MuseDataListener instances.
/// Provides a convenient way to create data listeners with custom data handlers.
class DataListenerFactory {
    static let TAG = "DataListenerFactory"

    /// Creates a MuseDataListener with a custom data handler.
    ///
    /// - Parameters:
    ///   - deviceId: The device ID to associate with this listener
    ///   - type: The data packet type to listen for
    ///   - onData: The handler to call when data is received
    ///   - isConnected: The connection state checker function
    /// - Returns: A configured MuseDataListener instance
    static func create(
        deviceId: String, type: IXNMuseDataPacketType, onData: @escaping DataHandler,
        isConnected: @escaping ConnectionStateChecker
    ) -> IXNMuseDataListener {
        return DataListener(
            deviceId: deviceId, type: type, onData: onData, isConnected: isConnected)
    }
}

/// Private implementation of MuseDataListener
private class DataListener: NSObject, IXNMuseDataListener {
    private let deviceId: String
    let type: IXNMuseDataPacketType
    private let onData: DataHandler
    private let isConnected: ConnectionStateChecker

    init(
        deviceId: String, type: IXNMuseDataPacketType, onData: @escaping DataHandler,
        isConnected: @escaping ConnectionStateChecker
    ) {
        self.deviceId = deviceId
        self.type = type
        self.onData = onData
        self.isConnected = isConnected
        super.init()
    }

    func receive(_ packet: IXNMuseDataPacket?, muse: IXNMuse?) {
        print("DataListener: receive called for device: \(deviceId), type: \(type.rawValue)")
        guard let packet = packet, let muse = muse else {
            print("DataListener: Received nil packet or muse for device: \(deviceId)")
            MuseLogger.warn(
                "Received data packet with nil packet or muse", tag: DataListenerFactory.TAG)
            return
        }

        print("DataListener: Processing packet for device: \(deviceId), type: \(type.rawValue)")
        do {
            // Check if device is still connected before processing
            if !isConnected(deviceId) {
                print(
                    "DataListener: Device \(deviceId) is not connected, stopping packet processing")
                // Log info level message about stopping packet processing
                MuseLogger.info(
                    "Stopping packet processing for disconnected device \(deviceId) (type: \(type.rawValue))",
                    tag: DataListenerFactory.TAG)
                return
            }

            print("DataListener: Building payload for device: \(deviceId)")
            let payload = buildPayload(from: packet, muse: muse, type: type)
            print("DataListener: Calling onData for device: \(deviceId)")
            onData(deviceId, type, payload)
            print("DataListener: onData completed for device: \(deviceId)")
        } catch {
            print(
                "DataListener: Error processing packet for device \(deviceId): \(error.localizedDescription)"
            )
            // Avoid crashing listener; skip malformed packets
            MuseLogger.warn(
                "Error processing packet: \(error.localizedDescription)",
                tag: DataListenerFactory.TAG)
        }
    }

    func receive(_ packet: IXNMuseArtifactPacket?, muse: IXNMuse?) {
        MuseLogger.debug(
            "Artifact packet received for device \(deviceId), type: \(type.rawValue)",
            tag: DataListenerFactory.TAG)

        guard let packet = packet, let muse = muse else {
            MuseLogger.warn(
                "Received artifact packet with nil packet or muse", tag: DataListenerFactory.TAG)
            return
        }

        do {
            // Only emit artifacts if we're registered for ARTIFACTS type
            if type == .artifacts {
                MuseLogger.debug(
                    "Processing artifact packet for device \(deviceId)",
                    tag: DataListenerFactory.TAG)
                let payload = buildArtifactPayload(packet)
                onData(deviceId, type, payload)
            } else {
                MuseLogger.debug(
                    "Ignoring artifact packet for device \(deviceId) - not registered for artifacts (type: \(type.rawValue))",
                    tag: DataListenerFactory.TAG)
            }
        } catch {
            // Avoid crashing listener; skip malformed packets
            MuseLogger.warn(
                "Error processing artifact packet: \(error.localizedDescription)",
                tag: DataListenerFactory.TAG)
        }
    }

    // MARK: - Payload Building

    private func buildPayload(
        from packet: IXNMuseDataPacket, muse: IXNMuse, type: IXNMuseDataPacketType
    ) -> [String: Any] {
        print("DataListener: buildPayload called for type: \(type.rawValue)")
        switch type {
        case .eeg:
            print("DataListener: Processing EEG packet")
            let channels = buildEegChannels(packet, includeAux: true)
            print("DataListener: EEG channels: \(channels)")
            let payload = wrapEegPayload(packet, channels: channels)
            print("DataListener: EEG payload: \(payload)")
            return payload
        case .ppg:
            return buildPpgPayload(packet, muse: muse)
        case .optics:
            return buildOpticsPayload(packet)
        case .battery:
            return buildBatteryPayload(packet)
        // Quality measurement packet types
        case .isGood:
            return buildEegQualityPayload(packet)
        case .hsiPrecision:
            return buildHsiPrecisionPayload(packet)
        case .isPpgGood:
            return buildPpgQualityPayload(packet)
        case .isHeartGood:
            return buildHeartQualityPayload(packet)
        // Alpha band power packet types
        case .alphaAbsolute, .alphaRelative, .alphaScore:
            return wrapEegPayload(packet, channels: buildEegChannels(packet, includeAux: true))
        // Beta band power packet types
        case .betaAbsolute, .betaRelative, .betaScore:
            return wrapEegPayload(packet, channels: buildEegChannels(packet, includeAux: true))
        // Delta band power packet types
        case .deltaAbsolute, .deltaRelative, .deltaScore:
            return wrapEegPayload(packet, channels: buildEegChannels(packet, includeAux: true))
        // Gamma band power packet types
        case .gammaAbsolute, .gammaRelative, .gammaScore:
            return wrapEegPayload(packet, channels: buildEegChannels(packet, includeAux: true))
        // Theta band power packet types
        case .thetaAbsolute, .thetaRelative, .thetaScore:
            return wrapEegPayload(packet, channels: buildEegChannels(packet, includeAux: true))
        // EEG processing packet types
        case .notchFilteredEeg, .varianceEeg, .varianceNotchFilteredEeg:
            return wrapEegPayload(packet, channels: buildEegChannels(packet, includeAux: true))
        // QUANTIZATION
        case .quantization:
            return wrapEegPayload(packet, channels: buildEegChannels(packet, includeAux: true))
        // Additional sensor data
        case .accelerometer:
            return buildAccelerometerPayload(packet)
        case .gyro:
            return buildGyroPayload(packet)
        case .magnetometer:
            return buildMagnetometerPayload(packet)
        case .pressure:
            return buildPressurePayload(packet)
        case .temperature:
            return buildTemperaturePayload(packet)
        case .ultraViolet:
            return buildUltraVioletPayload(packet)
        case .thermistor:
            return buildThermistorPayload(packet)
        case .isThermistorGood:
            return buildThermistorQualityPayload(packet)
        case .avgBodyTemperature:
            return buildAvgBodyTemperaturePayload(packet)
        case .drlRef:
            return buildDrlRefPayload(packet)
        case .cloudComputed:
            return buildCloudComputedPayload(packet)
        default:
            return [:]
        }
    }

    /// Helper function to read EEG channels from a packet.
    /// Always includes EEG1-EEG4, optionally includes AUX channels.
    private func buildEegChannels(_ packet: IXNMuseDataPacket, includeAux: Bool = false) -> [String:
        Double]
    {
        var channels: [String: Double] = [:]

        // Always include the 4 standard EEG channels
        if let values = packet.values() as? [NSNumber], values.count >= 4 {
            channels["EEG1"] = values[0].doubleValue
            channels["EEG2"] = values[1].doubleValue
            channels["EEG3"] = values[2].doubleValue
            channels["EEG4"] = values[3].doubleValue
        }

        // Optionally include AUX channels
        if includeAux, let values = packet.values() as? [NSNumber] {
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
        }

        return channels
    }

    /// Helper function to wrap EEG channel data with consistent payload structure.
    private func wrapEegPayload(_ packet: IXNMuseDataPacket, channels: [String: Double]) -> [String:
        Any]
    {
        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    /// Builds PPG payload from a MuseDataPacket.
    private func buildPpgPayload(_ packet: IXNMuseDataPacket, muse: IXNMuse) -> [String: Any] {
        var channels: [String: Any] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 3 {
            let ir = values[0].doubleValue
            let red = values[1].doubleValue
            let ambient = values[2].doubleValue

            channels["IR"] = ir
            channels["RED"] = red
            channels["AMBIENT"] = ambient

            // Optional: include microamps conversion (if available)
            // Note: iOS SDK doesn't have getPpgMicroamps equivalent, so we skip this
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    /// Builds optics payload from a MuseDataPacket.
    private func buildOpticsPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber] {
            for i in 0..<min(values.count, 16) {
                channels["OPTICS\(i + 1)"] = values[i].doubleValue
            }
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    /// Builds battery payload from a MuseDataPacket.
    private func buildBatteryPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var batteryLevel: Double = 0.0

        if let values = packet.values() as? [NSNumber], values.count > 0 {
            batteryLevel = values[0].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "battery_level": batteryLevel,
        ]
    }

    /// Builds EEG quality payload from IS_GOOD packet.
    private func buildEegQualityPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        print("DataListener: buildEegQualityPayload called")
        var channels: [String: Bool] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 4 {
            // EEG quality channels - treat non-zero as good contact
            channels["EEG1"] = values[0].doubleValue != 0.0
            channels["EEG2"] = values[1].doubleValue != 0.0
            channels["EEG3"] = values[2].doubleValue != 0.0
            channels["EEG4"] = values[3].doubleValue != 0.0
            print("DataListener: EEG Quality channels: \(channels)")
        } else {
            print("DataListener: No values found in IS_GOOD packet")
        }

        let payload: [String: Any] = [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
        print("DataListener: EEG Quality payload: \(payload)")
        return payload
    }

    /// Builds PPG quality payload from IS_PPG_GOOD packet.
    private func buildPpgQualityPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Bool] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 3 {
            let ambient = values[0].doubleValue
            let ir = values[1].doubleValue
            let red = values[2].doubleValue

            channels["AMBIENT"] = ambient != 0.0
            channels["IR"] = ir != 0.0
            channels["RED"] = red != 0.0
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    /// Builds heart quality payload from IS_HEART_GOOD packet.
    private func buildHeartQualityPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var isGood = true

        if let values = packet.values() as? [NSNumber], values.count > 0 {
            isGood = values[0].doubleValue != 0.0
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": ["HEART": isGood],
        ]
    }

    /// Builds HSI precision payload from HSI_PRECISION packet.
    private func buildHsiPrecisionPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: String] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 4 {
            // HSI precision channels - convert values to HsiPrecision enum names
            channels["EEG1"] = hsiPrecisionFromInt(values[0].intValue).rawValue
            channels["EEG2"] = hsiPrecisionFromInt(values[1].intValue).rawValue
            channels["EEG3"] = hsiPrecisionFromInt(values[2].intValue).rawValue
            channels["EEG4"] = hsiPrecisionFromInt(values[3].intValue).rawValue
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    /// Builds artifact payload from MuseArtifactPacket.
    private func buildArtifactPayload(_ packet: IXNMuseArtifactPacket) -> [String: Any] {
        return [
            "timestamp": packet.timestamp,
            "headbandOn": packet.headbandOn,
            "blink": packet.blink,
            "jawClench": packet.jawClench,
        ]
    }

    // MARK: - Additional Sensor Payloads

    private func buildAccelerometerPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 3 {
            channels["X"] = values[0].doubleValue
            channels["Y"] = values[1].doubleValue
            channels["Z"] = values[2].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    private func buildGyroPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 3 {
            channels["X"] = values[0].doubleValue
            channels["Y"] = values[1].doubleValue
            channels["Z"] = values[2].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    private func buildMagnetometerPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 3 {
            channels["X"] = values[0].doubleValue
            channels["Y"] = values[1].doubleValue
            channels["Z"] = values[2].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    private func buildPressurePayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 2 {
            channels["raw"] = values[0].doubleValue
            channels["averaged"] = values[1].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    private func buildTemperaturePayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var temperature: Double = 0.0

        if let values = packet.values() as? [NSNumber], values.count > 0 {
            temperature = values[0].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "temperature": temperature,
        ]
    }

    private func buildUltraVioletPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 3 {
            channels["UVA"] = values[0].doubleValue
            channels["UVB"] = values[1].doubleValue
            channels["average"] = values[2].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    private func buildThermistorPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var temperature: Double = 0.0

        if let values = packet.values() as? [NSNumber], values.count > 0 {
            temperature = values[0].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "temperature": temperature,
        ]
    }

    private func buildThermistorQualityPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var isGood = false

        if let values = packet.values() as? [NSNumber], values.count > 0 {
            isGood = values[0].boolValue
        }

        return [
            "timestamp": packet.timestamp(),
            "is_good": isGood,
        ]
    }

    private func buildAvgBodyTemperaturePayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var temperature: Double = 0.0

        if let values = packet.values() as? [NSNumber], values.count > 0 {
            temperature = values[0].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "temperature": temperature,
        ]
    }

    private func buildDrlRefPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber], values.count >= 2 {
            channels["DRL"] = values[0].doubleValue
            channels["REF"] = values[1].doubleValue
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }

    private func buildCloudComputedPayload(_ packet: IXNMuseDataPacket) -> [String: Any] {
        var channels: [String: Double] = [:]

        if let values = packet.values() as? [NSNumber] {
            for i in 0..<values.count {
                channels["CHANNEL\(i + 1)"] = values[i].doubleValue
            }
        }

        return [
            "timestamp": packet.timestamp(),
            "channels": channels,
        ]
    }
}
