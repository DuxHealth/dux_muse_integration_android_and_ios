import Foundation
import Foundation

/// Core service class for managing Muse device connections, data streaming, and device operations.
/// Handles device discovery, connection lifecycle, data listener registration, and quality monitoring.
/// Gets an EventEmitter object (dependency injection design pattern), for example a FlutterBridge.
/// 
/// - Parameters:
///   - emitter: The event emitter for sending events to Flutter
class MuseService: Callbacks, EventEmitter {
    private let emitter: EventEmitter
    private let deviceRegistry: DeviceRegistry
    private let deviceInfoMapper: DeviceInfoMapper
    private let permissionManager: PermissionManager
    
    // Muse SDK components
    private let museManager: IXNMuseManagerIos
    private var isScanning = false
    private var isDataStreaming = false
    private var activeSignals: Set<String> = []
    // Data listener tracking (similar to Kotlin's dataListeners map)
    private var dataListeners: [String: [IXNMuseDataPacketType: IXNMuseDataListener]] = [:]
    private var artifactListeners: [String: IXNMuseArtifactListener] = [:]
    
    init(emitter: EventEmitter) {
        self.emitter = emitter
        self.deviceRegistry = DeviceRegistry()
        self.deviceInfoMapper = DeviceInfoMapper()
        self.permissionManager = PermissionManager()
        
        // Initialize Muse manager
        guard let manager = IXNMuseManagerIos.sharedManager() else {
            fatalError("Failed to initialize Muse manager")
        }
        self.museManager = manager
        
        // Set MuseManager in DeviceRegistry (like Android)
        deviceRegistry.setMuseManager(manager)
        
        // Start the Muse SDK event loop
        IXNRunEventLoop()
        
        // Initialize data listener adapter
        // DataListenerFactory is stateless, no initialization needed
    }
    
    // MARK: - EventEmitter Implementation
    
    func emitEvent(type: String, data: [String: Any]) {
        emitter.emitEvent(type: type, data: data)
    }
    
    /// Maps Muse SDK packet types to our event types
    private func mapPacketTypeToEventType(_ packetType: IXNMuseDataPacketType) -> String {
        switch packetType {
        case .eeg:
            return "EEG"
        case .ppg:
            return "PPG"
        case .battery:
            return "BATTERY"
        case .isPpgGood:
            return "IS_PPG_GOOD"
        case .isHeartGood:
            return "IS_HEART_GOOD"
        case .artifacts:
            return "ARTIFACTS"
        // Advanced/Derived Features - Band Powers
        case .alphaAbsolute:
            return "ALPHA_ABSOLUTE"
        case .betaAbsolute:
            return "BETA_ABSOLUTE"
        case .deltaAbsolute:
            return "DELTA_ABSOLUTE"
        case .thetaAbsolute:
            return "THETA_ABSOLUTE"
        case .gammaAbsolute:
            return "GAMMA_ABSOLUTE"
        case .alphaRelative:
            return "ALPHA_RELATIVE"
        case .betaRelative:
            return "BETA_RELATIVE"
        case .deltaRelative:
            return "DELTA_RELATIVE"
        case .thetaRelative:
            return "THETA_RELATIVE"
        case .gammaRelative:
            return "GAMMA_RELATIVE"
        case .alphaScore:
            return "ALPHA_SCORE"
        case .betaScore:
            return "BETA_SCORE"
        case .deltaScore:
            return "DELTA_SCORE"
        case .thetaScore:
            return "THETA_SCORE"
        case .gammaScore:
            return "GAMMA_SCORE"
        // Advanced/Derived Features - Quality and Status
        case .isGood:
            return "IS_GOOD"
        case .hsiPrecision:
            return "HSI_PRECISION"
        // Advanced/Derived Features - EEG Processing
        case .notchFilteredEeg:
            return "NOTCH_FILTERED_EEG"
        case .varianceEeg:
            return "VARIANCE_EEG"
        case .varianceNotchFilteredEeg:
            return "VARIANCE_NOTCH_FILTERED_EEG"
        // Advanced/Derived Features - Quantization
        case .quantization:
            return "QUANTIZATION"
        // Additional sensor data
        case .optics:
            return "OPTICS"
        case .accelerometer:
            return "ACCELEROMETER"
        case .gyro:
            return "GYRO"
        case .magnetometer:
            return "MAGNETOMETER"
        case .pressure:
            return "PRESSURE"
        case .temperature:
            return "TEMPERATURE"
        case .ultraViolet:
            return "ULTRA_VIOLET"
        case .thermistor:
            return "THERMISTOR"
        case .isThermistorGood:
            return "IS_THERMISTOR_GOOD"
        case .avgBodyTemperature:
            return "AVG_BODY_TEMPERATURE"
        case .drlRef:
            return "DRL_REF"
        case .cloudComputed:
            return "CLOUD_COMPUTED"
        default:
            return "UNKNOWN"
        }
    }
    
    // MARK: - Callbacks Implementation
    
    func initializeSdk(result: @escaping FlutterResult) {
        MuseLogger.info("Initializing Muse SDK", tag: "MuseService")
        result(true)
    }
    
    func startDeviceScan(result: @escaping FlutterResult) {
        MuseLogger.info("Starting device scan", tag: "MuseService")
        isScanning = true
        result(true)
    }
    
    func stopDeviceScan(result: @escaping FlutterResult) {
        MuseLogger.info("Stopping device scan", tag: "MuseService")
        isScanning = false
        result(true)
    }
    
    func scanDevices(result: @escaping FlutterResult) {
        MuseLogger.info("Scanning devices", tag: "MuseService")
        result([])
    }
    
    func connectDevice(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Connecting to device: \(deviceId)", tag: "MuseService")
        
        // Get or create device from registry (like Android)
        guard let muse = deviceRegistry.getOrCreate(deviceId) else {
            MuseLogger.warn("Device not found: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Critical: Stop listening before connecting (required by iOS SDK)
        if isScanning {
            museManager.stopListening()
            isScanning = false
        }
        
        // Register connection listener for this device
        muse.register(ConnectionListenerAdapter(
            museService: self,
            deviceRegistry: deviceRegistry,
            deviceInfoMapper: deviceInfoMapper,
            emitter: emitter
        ))
        
        // Use runAsynchronously for easier connection management
        muse.runAsynchronously()
        
        // Store the device as connecting
        deviceRegistry.put(deviceId, muse: muse)
        
        // Emit connection status
        emitter.emitEvent(type: "connectionStatus", data: [
            "id": deviceId,
            "connectionState": "CONNECTING",
            "message": "Connecting to device..."
        ])
        
        result(true)
    }
    
    func disconnectDevice(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Disconnecting device: \(targetDeviceId)", tag: "MuseService")
        
        if let deviceId = deviceId {
            // Disconnect specific device
            guard let muse = deviceRegistry.get(deviceId) else {
                MuseLogger.warn("Connected device not found: \(deviceId)", tag: "MuseService")
                result(false)
                return
            }
            
            // Disconnect the device
            muse.disconnect()
            
            // Remove from connected devices
            deviceRegistry.remove(deviceId)
            
            // Emit disconnection status
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": Constants.ConnectionStates.DISCONNECTED,
                "message": "Device disconnected"
            ])
        } else {
            // Disconnect all devices
            let connectedDevices = deviceRegistry.getConnectedDevices()
            for (deviceId, muse) in connectedDevices {
                muse.disconnect()
                deviceRegistry.remove(deviceId)
                
                // Emit disconnection status for each device
                emitter.emitEvent(type: "connectionStatus", data: [
                    "id": deviceId,
                    "connectionState": Constants.ConnectionStates.DISCONNECTED,
                    "message": "Device disconnected"
                ])
            }
        }
        
        result(true)
    }
    
    func startDataStream(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting data stream for device: \(targetDeviceId)", tag: "MuseService")
        
        if let deviceId = deviceId {
            // Start data stream for specific device
            guard let muse = deviceRegistry.get(deviceId) else {
                MuseLogger.warn("Connected device not found for data streaming: \(deviceId)", tag: "MuseService")
                result(false)
                return
            }
            
            // Enable data transmission
            muse.enableDataTransmission(true)
            isDataStreaming = true
            
            MuseLogger.info("Started data streaming for device: \(deviceId)", tag: "MuseService")
        } else {
            // Start data stream for all connected devices
            let connectedDevices = deviceRegistry.getConnectedDevices()
            for (deviceId, muse) in connectedDevices {
                muse.enableDataTransmission(true)
            }
            isDataStreaming = true
            
            MuseLogger.info("Started data streaming for all devices: \(connectedDevices.count) devices", tag: "MuseService")
        }
        
        result(true)
    }
    
    func stopDataStream(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping data stream for device: \(targetDeviceId)", tag: "MuseService")
        
        if let deviceId = deviceId {
            // Stop data stream for specific device
            guard let muse = deviceRegistry.get(deviceId) else {
                MuseLogger.warn("Connected device not found for stopping data stream: \(deviceId)", tag: "MuseService")
                result(false)
                return
            }
            
            // Disable data transmission
            muse.enableDataTransmission(false)
            
            MuseLogger.info("Stopped data streaming for device: \(deviceId)", tag: "MuseService")
        } else {
            // Stop data stream for all connected devices
            let connectedDevices = deviceRegistry.getConnectedDevices()
            for (deviceId, muse) in connectedDevices {
                muse.enableDataTransmission(false)
            }
            isDataStreaming = false
            
            MuseLogger.info("Stopped data streaming for all devices: \(connectedDevices.count) devices", tag: "MuseService")
        }
        
        result(true)
    }
    
    func startEeg(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting EEG for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerTypeForDevices(deviceId, type: IXNMuseDataPacketType.eeg)
        if success {
            activeSignals.insert("eeg")
            MuseLogger.info("Started EEG streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopEeg(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping EEG for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterTypeForDevices(deviceId, type: IXNMuseDataPacketType.eeg)
        if success {
            activeSignals.remove("eeg")
            MuseLogger.info("Stopped EEG streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startPpg(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting PPG for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerTypeForDevices(deviceId, type: IXNMuseDataPacketType.ppg)
        if success {
            activeSignals.insert("ppg")
            MuseLogger.info("Started PPG streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopPpg(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping PPG for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterTypeForDevices(deviceId, type: IXNMuseDataPacketType.ppg)
        if success {
            activeSignals.remove("ppg")
            MuseLogger.info("Stopped PPG streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startFnir(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting fNIR for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerTypeForDevices(deviceId, type: IXNMuseDataPacketType.thermistor)
        if success {
            activeSignals.insert("fnir")
            MuseLogger.info("Started fNIR streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopFnir(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping fNIR for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterTypeForDevices(deviceId, type: IXNMuseDataPacketType.thermistor)
        if success {
            activeSignals.remove("fnir")
            MuseLogger.info("Stopped fNIR streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startEegQuality(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting EEG quality for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerTypeForDevices(deviceId, type: IXNMuseDataPacketType.isGood)
        if success {
            activeSignals.insert("eeg_quality")
            MuseLogger.info("Started EEG quality streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopEegQuality(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping EEG quality for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterTypeForDevices(deviceId, type: IXNMuseDataPacketType.isGood)
        if success {
            activeSignals.remove("eeg_quality")
            MuseLogger.info("Stopped EEG quality streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startPpgQuality(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting PPG quality for device: \(targetDeviceId)", tag: "MuseService")
        
        let types = [IXNMuseDataPacketType.isPpgGood, IXNMuseDataPacketType.isHeartGood]
        let success = types.allSatisfy { registerTypeForDevices(deviceId, type: $0) }
        if success {
        activeSignals.insert("ppg_quality")
            MuseLogger.info("Started PPG quality streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopPpgQuality(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping PPG quality for device: \(targetDeviceId)", tag: "MuseService")
        
        let types = [IXNMuseDataPacketType.isPpgGood, IXNMuseDataPacketType.isHeartGood]
        let success = types.allSatisfy { unregisterTypeForDevices(deviceId, type: $0) }
        if success {
            activeSignals.remove("ppg_quality")
            MuseLogger.info("Stopped PPG quality streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startFnirQuality(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting fNIR quality for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerTypeForDevices(deviceId, type: IXNMuseDataPacketType.isThermistorGood)
        if success {
            activeSignals.insert("fnir_quality")
            MuseLogger.info("Started fNIR quality streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopFnirQuality(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping fNIR quality for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterTypeForDevices(deviceId, type: IXNMuseDataPacketType.isThermistorGood)
        if success {
            activeSignals.remove("fnir_quality")
            MuseLogger.info("Stopped fNIR quality streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startArtifacts(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting artifacts for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerArtifactsForDevices(deviceId)
        if success {
            activeSignals.insert("artifacts")
            MuseLogger.info("Started artifacts streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopArtifacts(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping artifacts for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterArtifactsForDevices(deviceId)
        if success {
        activeSignals.remove("artifacts")
            MuseLogger.info("Stopped artifacts streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startHsiPrecision(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting HSI precision for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerTypeForDevices(deviceId, type: IXNMuseDataPacketType.hsiPrecision)
        if success {
        activeSignals.insert("hsi_precision")
            MuseLogger.info("Started HSI precision streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopHsiPrecision(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping HSI precision for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterTypeForDevices(deviceId, type: IXNMuseDataPacketType.hsiPrecision)
        if success {
        activeSignals.remove("hsi_precision")
            MuseLogger.info("Stopped HSI precision streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startBandPowers(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting band powers for device: \(targetDeviceId)", tag: "MuseService")
        
        let types = [
            IXNMuseDataPacketType.alphaAbsolute, IXNMuseDataPacketType.betaAbsolute,
            IXNMuseDataPacketType.deltaAbsolute, IXNMuseDataPacketType.thetaAbsolute,
            IXNMuseDataPacketType.gammaAbsolute, IXNMuseDataPacketType.alphaRelative,
            IXNMuseDataPacketType.betaRelative, IXNMuseDataPacketType.deltaRelative,
            IXNMuseDataPacketType.thetaRelative, IXNMuseDataPacketType.gammaRelative,
            IXNMuseDataPacketType.alphaScore, IXNMuseDataPacketType.betaScore,
            IXNMuseDataPacketType.deltaScore, IXNMuseDataPacketType.thetaScore,
            IXNMuseDataPacketType.gammaScore
        ]
        
        let success = types.allSatisfy { registerTypeForDevices(deviceId, type: $0) }
        if success {
        activeSignals.insert("band_powers")
            MuseLogger.info("Started band powers streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopBandPowers(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping band powers for device: \(targetDeviceId)", tag: "MuseService")
        
        let types = [
            IXNMuseDataPacketType.alphaAbsolute, IXNMuseDataPacketType.betaAbsolute,
            IXNMuseDataPacketType.deltaAbsolute, IXNMuseDataPacketType.thetaAbsolute,
            IXNMuseDataPacketType.gammaAbsolute, IXNMuseDataPacketType.alphaRelative,
            IXNMuseDataPacketType.betaRelative, IXNMuseDataPacketType.deltaRelative,
            IXNMuseDataPacketType.thetaRelative, IXNMuseDataPacketType.gammaRelative,
            IXNMuseDataPacketType.alphaScore, IXNMuseDataPacketType.betaScore,
            IXNMuseDataPacketType.deltaScore, IXNMuseDataPacketType.thetaScore,
            IXNMuseDataPacketType.gammaScore
        ]
        
        let success = types.allSatisfy { unregisterTypeForDevices(deviceId, type: $0) }
        if success {
        activeSignals.remove("band_powers")
            MuseLogger.info("Stopped band powers streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startEegDerived(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting EEG derived for device: \(targetDeviceId)", tag: "MuseService")
        
        let types = [
            IXNMuseDataPacketType.isGood,
            IXNMuseDataPacketType.notchFilteredEeg,
            IXNMuseDataPacketType.varianceEeg,
            IXNMuseDataPacketType.varianceNotchFilteredEeg
        ]
        
        let success = types.allSatisfy { registerTypeForDevices(deviceId, type: $0) }
        if success {
        activeSignals.insert("eeg_derived")
            MuseLogger.info("Started EEG derived streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopEegDerived(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping EEG derived for device: \(targetDeviceId)", tag: "MuseService")
        
        let types = [
            IXNMuseDataPacketType.isGood,
            IXNMuseDataPacketType.notchFilteredEeg,
            IXNMuseDataPacketType.varianceEeg,
            IXNMuseDataPacketType.varianceNotchFilteredEeg
        ]
        
        let success = types.allSatisfy { unregisterTypeForDevices(deviceId, type: $0) }
        if success {
        activeSignals.remove("eeg_derived")
            MuseLogger.info("Stopped EEG derived streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func startQuantization(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Starting quantization for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = registerTypeForDevices(deviceId, type: IXNMuseDataPacketType.quantization)
        if success {
        activeSignals.insert("quantization")
            MuseLogger.info("Started quantization streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
    
    func stopQuantization(deviceId: String?, result: @escaping FlutterResult) {
        let targetDeviceId = deviceId ?? "all"
        MuseLogger.info("Stopping quantization for device: \(targetDeviceId)", tag: "MuseService")
        
        let success = unregisterTypeForDevices(deviceId, type: IXNMuseDataPacketType.quantization)
        if success {
        activeSignals.remove("quantization")
            MuseLogger.info("Stopped quantization streaming for device: \(targetDeviceId)", tag: "MuseService")
        }
        
        result(success)
    }
       
    func getSupportedPresets(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Getting supported presets for device: \(deviceId)", tag: "MuseService")
        result([])
    }
    
    func getCurrentPreset(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Getting current preset for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.get(deviceId) else {
            MuseLogger.warn("Device not found for getting preset: \(deviceId)", tag: "MuseService")
            result(nil)
            return
        }
        
        // Get configuration to access current preset
        guard let config = muse.getConfiguration() else {
            MuseLogger.warn("Configuration not available for device: \(deviceId)", tag: "MuseService")
            result(nil)
            return
        }
        
        let currentPreset = config.getPreset()
        let presetString = DeviceInfoMapper.presetToString(currentPreset)
        
        MuseLogger.info("Current preset for device \(deviceId): \(presetString)", tag: "MuseService")
        result(presetString)
    }
    
    func setPreset(deviceId: String, presetName: String, result: @escaping FlutterResult) {
        MuseLogger.info("Setting preset \(presetName) for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.get(deviceId) else {
            MuseLogger.warn("Device not found for setting preset: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Convert preset name to IXNMusePreset
        guard let preset = DeviceInfoMapper.stringToPreset(presetName) else {
            MuseLogger.warn("Invalid preset name: \(presetName)", tag: "MuseService")
            result(false)
            return
        }
        
        // Set preset directly on the Muse object
        muse.setPreset(preset)
        
        MuseLogger.info("Successfully set preset \(presetName) for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func getDeviceInfo(deviceId: String?, result: @escaping FlutterResult) {
        MuseLogger.info("Getting device info for device: \(deviceId ?? "all")", tag: "MuseService")
        result([:])
    }
    
    func getAllDeviceInfo(result: @escaping FlutterResult) {
        MuseLogger.info("Getting all device info", tag: "MuseService")
        result([])
    }
    
    // MARK: - Centralized Data Listener Management
    
    /// Registers a data listener for a specific data packet type on target devices
    /// - Parameters:
    ///   - deviceId: Specific device ID or nil for all connected devices
    ///   - type: The data packet type to register
    /// - Returns: true if registration successful for all target devices
    private func registerTypeForDevices(deviceId: String?, type: IXNMuseDataPacketType) -> Bool {
        do {
            let targetDeviceIds: [String]
            if let deviceId = deviceId {
                targetDeviceIds = [deviceId]
            } else {
                // All connected devices - filter by connection state like Android
                targetDeviceIds = deviceRegistry.keys().filter { id in
                    deviceRegistry.get(id)?.getConnectionState() == .connected
                }
            }
            
            if targetDeviceIds.isEmpty {
                MuseLogger.warn("No connected devices found for registration", tag: "MuseService")
                return false
            }
            
            var allSuccessful = true
            for id in targetDeviceIds {
                guard let muse = deviceRegistry.get(id) else {
                    MuseLogger.warn("Device not found: \(id)", tag: "MuseService")
                    allSuccessful = false
                    continue
                }
                
                // Check if already registered
                if dataListeners[id]?[type] != nil {
                    MuseLogger.info("Listener already registered for \(type) on device \(id)", tag: "MuseService")
                    continue
                }
                
                // Create a specialized listener for this packet type using DataListenerFactory
                let listener = DataListenerFactory.create(
                    deviceId: id,
                    type: type,
                    onData: { [weak self] deviceId, packetType, payload in
                        self?.emitEvent(type: "dataPacket", data: [
                            "deviceId": deviceId,
                            "type": self?.mapPacketTypeToEventType(packetType) ?? "UNKNOWN",
                            "payload": payload,
                            "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000)
                        ])
                    },
                    isConnected: { [weak self] deviceId in
                        self?.deviceRegistry.get(deviceId)?.getConnectionState() == .connected
                    }
                )
                
                // Register the listener
                muse.registerDataListener(listener, type: type)
                
                // Track the listener
                if dataListeners[id] == nil {
                    dataListeners[id] = [:]
                }
                dataListeners[id]?[type] = listener
                
                MuseLogger.info("Registered listener for \(type) on device \(id)", tag: "MuseService")
            }
            
            return allSuccessful
        } catch {
            MuseLogger.error("Error registering type \(type) for device(s) \(deviceId ?? "ALL")", tag: "MuseService")
            return false
        }
    }
    
    /// Unregisters a data packet type from target devices
    /// - Parameters:
    ///   - deviceId: Specific device ID or nil for all devices
    ///   - type: The data packet type to unregister
    /// - Returns: true if unregistration successful for all target devices
    private func unregisterTypeForDevices(deviceId: String?, type: IXNMuseDataPacketType) -> Bool {
        do {
            let targetDeviceIds: [String]
            if let deviceId = deviceId {
                targetDeviceIds = [deviceId]
            } else {
                // All devices (connected and disconnected)
                targetDeviceIds = Array(dataListeners.keys)
            }
            
            if targetDeviceIds.isEmpty {
                return true // Nothing to unregister
            }
            
            var allSuccessful = true
            for id in targetDeviceIds {
                if !unregisterType(deviceId: id, type: type) {
                    allSuccessful = false
                }
            }
            
            return allSuccessful
        } catch {
            MuseLogger.error("Error unregistering type \(type) for device(s) \(deviceId ?? "ALL")", tag: "MuseService")
            return false
        }
    }
    
    /// Unregisters a specific data packet type from a single device
    /// - Parameters:
    ///   - deviceId: The device ID to unregister from
    ///   - type: The data packet type to unregister
    /// - Returns: true if unregistration successful, false otherwise
    private func unregisterType(deviceId: String, type: IXNMuseDataPacketType) -> Bool {
        do {
            guard let muse = deviceRegistry.get(deviceId) else {
                MuseLogger.warn("Device not found for unregistration: \(deviceId)", tag: "MuseService")
                return false
            }
            
            guard let listener = dataListeners[deviceId]?[type] else {
                MuseLogger.info("No listener found for \(type) on device \(deviceId)", tag: "MuseService")
                return true // Not an error if not registered
            }
            
            // Unregister the listener
            muse.unregisterDataListener(listener, type: type)
            
            // Remove from tracking
            dataListeners[deviceId]?.removeValue(forKey: type)
            if dataListeners[deviceId]?.isEmpty == true {
                dataListeners.removeValue(forKey: deviceId)
            }
            
            MuseLogger.info("Unregistered listener for \(type) on device \(deviceId)", tag: "MuseService")
            return true
        } catch {
            MuseLogger.error("Error unregistering listener for \(type) on \(deviceId)", tag: "MuseService")
            return false
        }
    }
    
    /// Registers artifact listener for target devices
    /// - Parameters:
    ///   - deviceId: Specific device ID or nil for all connected devices
    /// - Returns: true if registration successful for all target devices
    private func registerArtifactsForDevices(deviceId: String?) -> Bool {
        do {
            let targetDeviceIds: [String]
            if let deviceId = deviceId {
                targetDeviceIds = [deviceId]
            } else {
                // All connected devices
                targetDeviceIds = Array(deviceRegistry.getConnectedDevices().keys)
            }
            
            if targetDeviceIds.isEmpty {
                MuseLogger.warn("No connected devices found for artifact registration", tag: "MuseService")
                return false
            }
            
            var allSuccessful = true
            for id in targetDeviceIds {
                guard let muse = deviceRegistry.get(id) else {
                    MuseLogger.warn("Connected device not found: \(id)", tag: "MuseService")
                    allSuccessful = false
                    continue
                }
                
                // Check if already registered
                if artifactListeners[id] != nil {
                    MuseLogger.info("Artifact listener already registered on device \(id)", tag: "MuseService")
                    continue
                }
                
                // Create a specialized listener for artifacts using DataListenerFactory
                let listener = DataListenerFactory.create(
                    deviceId: id,
                    type: .artifacts,
                    onData: { [weak self] deviceId, packetType, payload in
                        self?.emitEvent(type: "dataPacket", data: [
                            "deviceId": deviceId,
                            "type": "ARTIFACTS",
                            "payload": payload,
                            "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000)
                        ])
                    },
                    isConnected: { [weak self] deviceId in
                        self?.deviceRegistry.get(deviceId)?.getConnectionState() == .connected
                    }
                )
                
                // Register the artifact listener
                muse.registerArtifactListener(listener)
                
                // Track the listener
                artifactListeners[id] = listener
                
                MuseLogger.info("Registered artifact listener on device \(id)", tag: "MuseService")
                MuseLogger.debug("Artifact listener type: \(listener.type.rawValue)", tag: "MuseService")
            }
            
            return allSuccessful
        } catch {
            MuseLogger.error("Error registering artifacts for device(s) \(deviceId ?? "ALL")", tag: "MuseService")
            return false
        }
    }
    
    /// Unregisters artifact listener from target devices
    /// - Parameters:
    ///   - deviceId: Specific device ID or nil for all devices
    /// - Returns: true if unregistration successful for all target devices
    private func unregisterArtifactsForDevices(deviceId: String?) -> Bool {
        do {
            let targetDeviceIds: [String]
            if let deviceId = deviceId {
                targetDeviceIds = [deviceId]
            } else {
                // All devices (connected and disconnected)
                targetDeviceIds = Array(artifactListeners.keys)
            }
            
            if targetDeviceIds.isEmpty {
                return true // Nothing to unregister
            }
            
            var allSuccessful = true
            for id in targetDeviceIds {
                guard let muse = deviceRegistry.get(id) else {
                    MuseLogger.warn("Connected device not found for artifact unregistration: \(id)", tag: "MuseService")
                    allSuccessful = false
                    continue
                }
                
                guard let listener = artifactListeners[id] else {
                    MuseLogger.info("No artifact listener found on device \(id)", tag: "MuseService")
                    continue
                }
                
                // Unregister the artifact listener
                muse.unregisterArtifactListener(listener)
                
                // Remove from tracking
                artifactListeners.removeValue(forKey: id)
                
                MuseLogger.info("Unregistered artifact listener on device \(id)", tag: "MuseService")
            }
            
            return allSuccessful
        } catch {
            MuseLogger.error("Error unregistering artifacts for device(s) \(deviceId ?? "ALL")", tag: "MuseService")
            return false
        }
    }
}

// MARK: - EventEmitter Protocol
protocol EventEmitter {
    func emitEvent(type: String, data: [String: Any])
}
