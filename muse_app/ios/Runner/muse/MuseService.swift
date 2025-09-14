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
    private var dataListenerAdapter: DataListenerAdapter?
    
    init(emitter: EventEmitter, deviceRegistry: DeviceRegistry, deviceInfoMapper: DeviceInfoMapper, permissionManager: PermissionManager) {
        self.emitter = emitter
        self.deviceRegistry = deviceRegistry
        self.deviceInfoMapper = deviceInfoMapper
        self.permissionManager = permissionManager
        
        // Initialize Muse manager
        guard let manager = IXNMuseManagerIos.sharedManager() else {
            fatalError("Failed to initialize Muse manager")
        }
        self.museManager = manager
        
        // Start the Muse SDK event loop
        IXNRunEventLoop()
        
        // Initialize data listener adapter
        self.dataListenerAdapter = DataListenerAdapter(
            museService: self,
            deviceRegistry: deviceRegistry,
            deviceInfoMapper: deviceInfoMapper,
            emitter: emitter
        )
    }
    
    // MARK: - EventEmitter Implementation
    
    func emitEvent(type: String, data: [String: Any]) {
        emitter.emitEvent(type: type, data: data)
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
        
        // Find the device in discovered devices
        guard let muse = deviceRegistry.getDiscoveredDevice(deviceId: deviceId) else {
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
        deviceRegistry.addConnectedDevice(muse, deviceId: deviceId)
        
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
            guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
                MuseLogger.warn("Connected device not found: \(deviceId)", tag: "MuseService")
                result(false)
                return
            }
            
            // Disconnect the device
            muse.disconnect()
            
            // Remove from connected devices
            deviceRegistry.removeConnectedDevice(deviceId: deviceId)
            
            // Emit disconnection status
            emitter.emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "DISCONNECTED",
                "message": "Device disconnected"
            ])
        } else {
            // Disconnect all devices
            let connectedDevices = deviceRegistry.getAllConnectedDevices()
            for (deviceId, muse) in connectedDevices {
                muse.disconnect()
                deviceRegistry.removeConnectedDevice(deviceId: deviceId)
                
                // Emit disconnection status for each device
                emitter.emitEvent(type: "connectionStatus", data: [
                    "id": deviceId,
                    "connectionState": "DISCONNECTED",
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
            guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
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
            let connectedDevices = deviceRegistry.getAllConnectedDevices()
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
            guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
                MuseLogger.warn("Connected device not found for stopping data stream: \(deviceId)", tag: "MuseService")
                result(false)
                return
            }
            
            // Disable data transmission
            muse.enableDataTransmission(false)
            
            MuseLogger.info("Stopped data streaming for device: \(deviceId)", tag: "MuseService")
        } else {
            // Stop data stream for all connected devices
            let connectedDevices = deviceRegistry.getAllConnectedDevices()
            for (deviceId, muse) in connectedDevices {
                muse.enableDataTransmission(false)
            }
            isDataStreaming = false
            
            MuseLogger.info("Stopped data streaming for all devices: \(connectedDevices.count) devices", tag: "MuseService")
        }
        
        result(true)
    }
    
    func startEeg(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting EEG for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting EEG: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register data listener for EEG packets
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.eeg)
        activeSignals.insert("eeg")
        
        MuseLogger.info("Started EEG streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopEeg(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping EEG for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping EEG: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister data listener for EEG packets
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.eeg)
        activeSignals.remove("eeg")
        
        MuseLogger.info("Stopped EEG streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startPpg(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting PPG for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting PPG: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register data listener for PPG packets
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.ppg)
        activeSignals.insert("ppg")
        
        MuseLogger.info("Started PPG streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopPpg(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping PPG for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping PPG: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister data listener for PPG packets
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.ppg)
        activeSignals.remove("ppg")
        
        MuseLogger.info("Stopped PPG streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startFnir(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting fNIR for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopFnir(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping fNIR for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startEegQuality(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting EEG quality for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopEegQuality(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping EEG quality for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startPpgQuality(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting PPG quality for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting PPG quality: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register data listener for PPG quality packets
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.isPpgGood)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.isHeartGood)
        activeSignals.insert("ppg_quality")
        
        MuseLogger.info("Started PPG quality streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopPpgQuality(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping PPG quality for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping PPG quality: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister data listener for PPG quality packets
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.isPpgGood)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.isHeartGood)
        activeSignals.remove("ppg_quality")
        
        MuseLogger.info("Stopped PPG quality streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startFnirQuality(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting fNIR quality for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopFnirQuality(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping fNIR quality for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startArtifacts(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting artifacts for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting artifacts: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register artifact listener
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.registerArtifactListener(dataListener)
        activeSignals.insert("artifacts")
        
        MuseLogger.info("Started artifacts streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopArtifacts(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping artifacts for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping artifacts: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister artifact listener
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.unregisterArtifactListener(dataListener)
        activeSignals.remove("artifacts")
        
        MuseLogger.info("Stopped artifacts streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startHsiPrecision(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting HSI precision for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting HSI precision: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register HSI precision listener
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.hsiPrecision)
        activeSignals.insert("hsi_precision")
        
        MuseLogger.info("Started HSI precision streaming for device: \(deviceId)", tag: "MuseService")
        MuseLogger.info("Registered HSI precision listener for packet type: \(IXNMuseDataPacketType.hsiPrecision.rawValue)", tag: "MuseService")
        result(true)
    }
    
    func stopHsiPrecision(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping HSI precision for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping HSI precision: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister HSI precision listener
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.hsiPrecision)
        activeSignals.remove("hsi_precision")
        
        MuseLogger.info("Stopped HSI precision streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startBandPowers(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting band powers for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting band powers: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register band power listeners
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        // Register all band power types
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.alphaAbsolute)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.betaAbsolute)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.deltaAbsolute)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.thetaAbsolute)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.gammaAbsolute)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.alphaRelative)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.betaRelative)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.deltaRelative)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.thetaRelative)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.gammaRelative)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.alphaScore)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.betaScore)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.deltaScore)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.thetaScore)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.gammaScore)
        
        activeSignals.insert("band_powers")
        
        MuseLogger.info("Started band powers streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopBandPowers(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping band powers for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping band powers: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister band power listeners
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister all band power types
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.alphaAbsolute)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.betaAbsolute)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.deltaAbsolute)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.thetaAbsolute)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.gammaAbsolute)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.alphaRelative)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.betaRelative)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.deltaRelative)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.thetaRelative)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.gammaRelative)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.alphaScore)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.betaScore)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.deltaScore)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.thetaScore)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.gammaScore)
        
        activeSignals.remove("band_powers")
        
        MuseLogger.info("Stopped band powers streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startEegDerived(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting EEG derived for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting EEG derived: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register EEG derived listeners
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        // Register EEG derived types
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.isGood)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.notchFilteredEeg)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.varianceEeg)
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.varianceNotchFilteredEeg)
        
        activeSignals.insert("eeg_derived")
        
        MuseLogger.info("Started EEG derived streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopEegDerived(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping EEG derived for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping EEG derived: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister EEG derived listeners
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister EEG derived types
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.isGood)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.notchFilteredEeg)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.varianceEeg)
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.varianceNotchFilteredEeg)
        
        activeSignals.remove("eeg_derived")
        
        MuseLogger.info("Stopped EEG derived streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func startQuantization(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Starting quantization for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for starting quantization: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Register quantization listener
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.registerDataListener(dataListener, type: IXNMuseDataPacketType.quantization)
        activeSignals.insert("quantization")
        
        MuseLogger.info("Started quantization streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func stopQuantization(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Stopping quantization for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
            MuseLogger.warn("Device not found for stopping quantization: \(deviceId)", tag: "MuseService")
            result(false)
            return
        }
        
        // Unregister quantization listener
        guard let dataListener = dataListenerAdapter else {
            MuseLogger.error("Data listener adapter not initialized", tag: "MuseService")
            result(false)
            return
        }
        
        muse.unregisterDataListener(dataListener, type: IXNMuseDataPacketType.quantization)
        activeSignals.remove("quantization")
        
        MuseLogger.info("Stopped quantization streaming for device: \(deviceId)", tag: "MuseService")
        result(true)
    }
    
    func getSupportedPresets(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Getting supported presets for device: \(deviceId)", tag: "MuseService")
        result([])
    }
    
    func getCurrentPreset(deviceId: String, result: @escaping FlutterResult) {
        MuseLogger.info("Getting current preset for device: \(deviceId)", tag: "MuseService")
        
        // Find the connected device
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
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
        guard let muse = deviceRegistry.getConnectedDevice(deviceId: deviceId) else {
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
}

// MARK: - EventEmitter Protocol
protocol EventEmitter {
    func emitEvent(type: String, data: [String: Any])
}
