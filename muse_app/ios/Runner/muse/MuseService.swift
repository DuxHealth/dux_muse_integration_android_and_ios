import Foundation

/**
 * Core service class for managing Muse device connections, data streaming, and device operations.
 * Handles device discovery, connection lifecycle, data listener registration, and quality monitoring.
 * Gets an EventEmitter object (dependency injection design pattern), for example a FlutterBridge.
 * 
 * - Parameters:
 *   - emitter: The event emitter for sending events to Flutter
 */
public class MuseService: Callbacks {
    
    
    private var emitter: EventEmitter?
    private let deviceRegistry: DeviceRegistry
    private let deviceInfoMapper: DeviceInfoMapper
    private let permissionManager: PermissionManager
    
    // Muse SDK components
    private let museManager: IXNMuseManagerIos
    private var isInitialized: Bool = false
    private var isScanning: Bool = false
    private var isDataStreaming: Bool = false
    private var activeSignals: Set<String> = []
    
    // Data listener tracking (similar to Kotlin's dataListeners map)
    private var dataListeners: [String: [IXNMuseDataPacketType: IXNMuseDataListener]] = [:]
    private var artifactListeners: [String: IXNMuseDataListener] = [:]
    
    // Connection and error listener tracking (matching Kotlin structure)
    private var connectionListeners: [String: IXNMuseConnectionListener] = [:]
    private var errorListeners: [String: IXNErrorListener] = [:]
    
    // Battery tracking (matching Kotlin structure)
    private var batterySnapshots: [String: Double] = [:]
    
    // Connection timeout tracking (matching Kotlin structure)
    private var connectionTimeouts: [String: Timer] = [:]
    
    // App-initiated disconnection tracking (matching Kotlin structure)
    private var appInitiatedDisconnections: Set<String> = []
    
    init(emitter: EventEmitter?) {
        self.emitter = emitter
        self.deviceRegistry = DeviceRegistry()
        self.deviceInfoMapper = DeviceInfoMapper()
        self.permissionManager = PermissionManager()
        self.museManager = IXNMuseManagerIos()
        
        // DataListenerFactory is stateless, no initialization needed
    }
    
    /// Sets the event emitter for this service.
    /// 
    /// - Parameter emitter: The event emitter to use for sending events
    public func setEmitter(_ emitter: EventEmitter?) {
        self.emitter = emitter
    }
    
    // MARK: - EventEmitter Implementation
    
    public func emitEvent(type: String, data: [String: Any]) {
        emitter?.emitEvent(type: type, data: data)
    }
    
    /// Emits an event with the specified type and data.
    /// Matches Android MuseService.emit() pattern exactly.
    public func emit(type: String, data: [String: Any]) {
        emitter?.emit(type: type, data: data)
    }
    
    /// Emits a typed AppEvent object directly.
    /// Matches Android MuseService.emitEvent() pattern exactly.
    private func emitEvent(event: AppEvent) {
        if let eventEmitterEx = emitter as? EventEmitterEx {
            eventEmitterEx.emitEvent(event: event)
        } else {
            let (type, data) = EventPayloadMapper.toTypeAndData(event)
            emit(type: type, data: data)
        }
    }
    
    /// Maps Muse SDK packet types to our event types
    private func mapPacketTypeToEventType(_ packetType: IXNMuseDataPacketType) -> String {
        switch packetType {
        case .eeg:
            return "eeg"
        case .accelerometer:
            return "accelerometer"
        case .gyroscope:
            return "gyroscope"
        case .magnetometer:
            return "magnetometer"
        case .battery:
            return "battery"
        case .drs:
            return "drs"
        case .quantization:
            return "quantization"
        case .horseshoe:
            return "horseshoe"
        case .isGood:
            return "isGood"
        case .isUserGood:
            return "isUserGood"
        case .concentration:
            return "concentration"
        case .mellow:
            return "mellow"
        case .alphaAbsolute:
            return "alphaAbsolute"
        case .betaAbsolute:
            return "betaAbsolute"
        case .deltaAbsolute:
            return "deltaAbsolute"
        case .thetaAbsolute:
            return "thetaAbsolute"
        case .gammaAbsolute:
            return "gammaAbsolute"
        case .alphaRelative:
            return "alphaRelative"
        case .betaRelative:
            return "betaRelative"
        case .deltaRelative:
            return "deltaRelative"
        case .thetaRelative:
            return "thetaRelative"
        case .gammaRelative:
            return "gammaRelative"
        case .alphaSessionScore:
            return "alphaSessionScore"
        case .betaSessionScore:
            return "betaSessionScore"
        case .deltaSessionScore:
            return "deltaSessionScore"
        case .thetaSessionScore:
            return "thetaSessionScore"
        case .gammaSessionScore:
            return "gammaSessionScore"
        case .alphaTheta:
            return "alphaTheta"
        case .betaAlpha:
            return "betaAlpha"
        case .gammaBeta:
            return "gammaBeta"
        case .bandPower:
            return "bandPower"
        case .jstn:
            return "jstn"
        case .jstnPpg:
            return "jstnPpg"
        case .touchingForehead:
            return "touchingForehead"
        case .eegDroppedSamples:
            return "eegDroppedSamples"
        case .accelerometerDroppedSamples:
            return "accelerometerDroppedSamples"
        case .gyroscopeDroppedSamples:
            return "gyroscopeDroppedSamples"
        case .magnetometerDroppedSamples:
            return "magnetometerDroppedSamples"
        case .ppg:
            return "ppg"
        case .ppgDroppedSamples:
            return "ppgDroppedSamples"
        case .isPpgGood:
            return "isPpgGood"
        case .isHeartGood:
            return "isHeartGood"
        case .heartRate:
            return "heartRate"
        case .heartRateVariability:
            return "heartRateVariability"
        case .breathingRate:
            return "breathingRate"
        case .sweat:
            return "sweat"
        case .museElements:
            return "museElements"
        case .museElementsDroppedSamples:
            return "museElementsDroppedSamples"
        case .museElementsTimestamp:
            return "museElementsTimestamp"
        case .museElementsVersion:
            return "museElementsVersion"
        @unknown default:
            return "UNKNOWN"
        }
    }
    
    // MARK: - Data Listener Registration
    
    /// Registers a data listener for the specified device and packet type.
    /// Matches Android MuseService.registerDataListener() pattern exactly.
    public func registerDataListener(deviceId: String, packetType: IXNMuseDataPacketType) {
        guard let device = deviceRegistry.getDevice(deviceId: deviceId) else {
            MuseLogger.warn("Cannot register data listener: device not found: \(deviceId)", tag: "MuseService")
            return
        }
        
        // Create data listener using DataListenerFactory
        let dataListener = DataListenerFactory.create(
            deviceId: deviceId,
            packetType: packetType,
            onData: { [weak self] deviceId, packetType, payload in
                self?.handleDataPacket(deviceId: deviceId, packetType: packetType, payload: payload)
            },
            isConnected: { [weak self] deviceId in
                self?.deviceRegistry.isConnected(deviceId: deviceId)
            }
        )
        
        // Store listener for cleanup
        if dataListeners[deviceId] == nil {
            dataListeners[deviceId] = [:]
        }
        dataListeners[deviceId]?[packetType] = dataListener
        
        // Register with Muse SDK
        device.registerDataListener(dataListener, for: packetType)
        
        MuseLogger.debug("Registered data listener for device: \(deviceId), type: \(mapPacketTypeToEventType(packetType))", tag: "MuseService")
    }
    
    /// Unregisters a data listener for the specified device and packet type.
    /// Matches Android MuseService.unregisterDataListener() pattern exactly.
    public func unregisterDataListener(deviceId: String, packetType: IXNMuseDataPacketType) {
        guard let device = deviceRegistry.getDevice(deviceId: deviceId) else {
            MuseLogger.warn("Cannot unregister data listener: device not found: \(deviceId)", tag: "MuseService")
            return
        }
        
        // Remove from tracking
        dataListeners[deviceId]?[packetType] = nil
        if dataListeners[deviceId]?.isEmpty == true {
            dataListeners[deviceId] = nil
        }
        
        // Unregister from Muse SDK
        device.unregisterDataListener(for: packetType)
        
        MuseLogger.debug("Unregistered data listener for device: \(deviceId), type: \(mapPacketTypeToEventType(packetType))", tag: "MuseService")
    }
    
    /// Handles data packet received from DataListenerFactory.
    /// Matches Android MuseService.handleDataPacket() pattern exactly.
    private func handleDataPacket(deviceId: String, packetType: IXNMuseDataPacketType, payload: [String: Any]) {
        let eventType = mapPacketTypeToEventType(packetType)
        
        // Create AppEvent for typed emission
        let event = AppEvent(
            type: eventType,
            data: [
                "deviceId": deviceId,
                "type": eventType,
                "payload": payload,
                "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000)
            ]
        )
        
        // Emit using the same pattern as Android
        if emitter is EventEmitterEx {
            emitEvent(event: event)
        } else {
            emit(type: eventType, data: [
                "deviceId": deviceId,
                "type": eventType,
                "payload": payload,
                "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000)
            ])
        }
    }
    
    // MARK: - Core MuseService API (matching Kotlin)
    
    /// Initializes the Muse SDK and sets up the MuseManager instance.
    /// Must be called before any other operations can be performed.
    /// 
    /// - Returns: true if initialization successful, false otherwise
    public func initialize() -> Bool {
        do {
            if isInitialized { return true }
            // TODO: Initialize Muse SDK properly
            deviceRegistry.setMuseManager(museManager)
            isInitialized = true
            return true
        } catch {
            MuseLogger.error("Failed to initialize Muse SDK: \(error.localizedDescription)", tag: "MuseService")
            isInitialized = false
            return false
        }
    }
    
    /// Starts scanning for available Muse devices in the vicinity.
    /// Begins listening for device advertisements and discovery events.
    /// 
    /// - Returns: true if scanning started successfully, false otherwise
    public func startScan() -> Bool {
        do {
            if !isInitialized { return false }
            if isScanning { return false }
            // TODO: Start Muse SDK scanning
            isScanning = true
            emitScanStatus(Constants.ScanStatus.STARTED, message: "Device scanning started")
            return true
        } catch {
            MuseLogger.error("Failed to start device scan: \(error.localizedDescription)", tag: "MuseService")
            emitError(Constants.EventTypes.SCAN_ERROR, error: "Failed to start device scan", details: error.localizedDescription)
            isScanning = false
            return false
        }
    }
    
    /// Stops the device scanning process.
    /// Ceases listening for device advertisements and discovery events.
    /// 
    /// - Returns: true if scanning stopped successfully, false otherwise
    public func stopScan() -> Bool {
        do {
            if !isScanning { return false }
            // TODO: Stop Muse SDK scanning
            isScanning = false
            emitScanStatus(Constants.ScanStatus.STOPPED, message: "Device scanning stopped")
            return true
        } catch {
            MuseLogger.error("Failed to stop device scan: \(error.localizedDescription)", tag: "MuseService")
            emitError(Constants.EventTypes.SCAN_ERROR, error: "Failed to stop device scan", details: error.localizedDescription)
            return false
        }
    }
    
    /// Attempts to connect to a specific Muse device by its ID.
    /// Registers listeners and starts the connection process asynchronously.
    /// 
    /// - Parameter deviceId: The unique identifier of the device to connect to
    /// - Returns: true if connection process started successfully, false otherwise
    public func connect(deviceId: String) -> Bool {
        do {
            if !isInitialized { return false }
            guard let muse = deviceRegistry.getOrCreate(deviceId) else { return false }
            // If already connected, treat as success
            // TODO: Check connection state properly
            registerDeviceListeners(deviceId: deviceId, muse: muse)
            // TODO: Start connection process
            startConnectionTimeout(deviceId: deviceId)
            return true
        } catch {
            MuseLogger.error("Failed to connect to device \(deviceId): \(error.localizedDescription)", tag: "MuseService")
            unregisterDeviceListeners(deviceId: deviceId)
            return false
        }
    }
    
    /// Disconnects from one or all connected devices.
    /// Marks disconnections as app-initiated to distinguish from unexpected disconnections.
    /// 
    /// - Parameter deviceId: Specific device ID to disconnect, or nil to disconnect all devices
    /// - Returns: true if disconnection process started successfully, false otherwise
    public func disconnect(deviceId: String? = nil) -> Bool {
        do {
            let ids = deviceId == nil ? Array(deviceRegistry.keys()) : [deviceId!]
            if ids.isEmpty { return false }
            for id in ids {
                // Mark as app-initiated disconnection
                appInitiatedDisconnections.insert(id)
                cleanupDevice(deviceId: id)
            }
            return true
        } catch {
            MuseLogger.error("Failed to disconnect device(s): \(error.localizedDescription)", tag: "MuseService")
            return false
        }
    }
    
    // MARK: - Per-signal controls (matching Kotlin API)
    
    /// Starts EEG data streaming for specified device(s).
    public func startEeg(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .eeg)
    }
    
    /// Stops EEG data streaming for specified device(s).
    public func stopEeg(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .eeg)
    }
    
    /// Starts PPG data streaming for specified device(s).
    public func startPpg(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .ppg)
    }
    
    /// Stops PPG data streaming for specified device(s).
    public func stopPpg(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .ppg)
    }
    
    /// Starts fNIRS data streaming for specified device(s).
    public func startFnir(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .optics)
    }
    
    /// Stops fNIRS data streaming for specified device(s).
    public func stopFnir(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .optics)
    }
    
    /// Starts QUANTIZATION data streaming for specified device(s).
    public func startQuantization(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .quantization)
    }
    
    /// Stops QUANTIZATION data streaming for specified device(s).
    public func stopQuantization(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .quantization)
    }
    
    // MARK: - Quality measurement controls (matching Kotlin API)
    
    /// Start EEG quality measurement for specified device(s).
    public func startEegQuality(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .isGood)
    }
    
    /// Stop EEG quality measurement for specified device(s).
    public func stopEegQuality(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .isGood)
    }
    
    /// Start PPG quality measurement for specified device(s).
    public func startPpgQuality(deviceId: String? = nil) -> Bool {
        let ppgGood = registerTypeForDevices(deviceId, type: .isPpgGood)
        let heartGood = registerTypeForDevices(deviceId, type: .isHeartGood)
        return ppgGood && heartGood
    }
    
    /// Stop PPG quality measurement for specified device(s).
    public func stopPpgQuality(deviceId: String? = nil) -> Bool {
        let ppgGood = unregisterTypeForDevices(deviceId, type: .isPpgGood)
        let heartGood = unregisterTypeForDevices(deviceId, type: .isHeartGood)
        return ppgGood && heartGood
    }
    
    /// Start fNIRS quality measurement for specified device(s).
    public func startFnirQuality(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .artifacts)
    }
    
    /// Stop fNIRS quality measurement for specified device(s).
    public func stopFnirQuality(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .artifacts)
    }
    
    /// Start artifacts detection for specified device(s).
    public func startArtifacts(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .artifacts)
    }
    
    /// Stop artifacts detection for specified device(s).
    public func stopArtifacts(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .artifacts)
    }
    
    // MARK: - EEG-derived controls (matching Kotlin API)
    
    /// Start HSI precision measurement for specified device(s).
    public func startHsiPrecision(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .hsiPrecision)
    }
    
    /// Stop HSI precision measurement for specified device(s).
    public func stopHsiPrecision(deviceId: String? = nil) -> Bool {
        return unregisterTypeForDevices(deviceId, type: .hsiPrecision)
    }
    
    /// Start band powers measurement for specified device(s).
    public func startBandPowers(deviceId: String? = nil) -> Bool {
        let types: [IXNMuseDataPacketType] = [
            .alphaAbsolute, .alphaRelative, .alphaScore,
            .betaAbsolute, .betaRelative, .betaScore,
            .deltaAbsolute, .deltaRelative, .deltaScore,
            .gammaAbsolute, .gammaRelative, .gammaScore,
            .thetaAbsolute, .thetaRelative, .thetaScore
        ]
        return types.allSatisfy { registerTypeForDevices(deviceId, type: $0) }
    }
    
    /// Stop band powers measurement for specified device(s).
    public func stopBandPowers(deviceId: String? = nil) -> Bool {
        let types: [IXNMuseDataPacketType] = [
            .alphaAbsolute, .alphaRelative, .alphaScore,
            .betaAbsolute, .betaRelative, .betaScore,
            .deltaAbsolute, .deltaRelative, .deltaScore,
            .gammaAbsolute, .gammaRelative, .gammaScore,
            .thetaAbsolute, .thetaRelative, .thetaScore
        ]
        return types.allSatisfy { unregisterTypeForDevices(deviceId, type: $0) }
    }
    
    /// Start other EEG-derived measurements for specified device(s).
    public func startEegDerived(deviceId: String? = nil) -> Bool {
        let types: [IXNMuseDataPacketType] = [
            .notchFilteredEeg, .varianceEeg, .varianceNotchFilteredEeg
        ]
        return types.allSatisfy { registerTypeForDevices(deviceId, type: $0) }
    }
    
    /// Stop other EEG-derived measurements for specified device(s).
    public func stopEegDerived(deviceId: String? = nil) -> Bool {
        let types: [IXNMuseDataPacketType] = [
            .notchFilteredEeg, .varianceEeg, .varianceNotchFilteredEeg
        ]
        return types.allSatisfy { unregisterTypeForDevices(deviceId, type: $0) }
    }
    
    // MARK: - Device information (matching Kotlin API)
    
    /// Get comprehensive device information for a specific device.
    public func getDeviceInfo(deviceId: String?) -> [String: Any]? {
        do {
            if let deviceId = deviceId {
                guard let muse = deviceRegistry.get(deviceId) else { return nil }
                let batterySnapshot = batterySnapshots[deviceId]
                return deviceInfoMapper.buildComprehensive(muse, batterySnapshot: batterySnapshot)
            } else {
                // Return first available device if no specific ID
                let devices = deviceRegistry.keys()
                if let firstDeviceId = devices.first,
                   let firstDevice = deviceRegistry.get(firstDeviceId) {
                    let batterySnapshot = batterySnapshots[firstDeviceId]
                    return deviceInfoMapper.buildComprehensive(firstDevice, batterySnapshot: batterySnapshot)
                }
                return nil
            }
        } catch {
            MuseLogger.error("Error getting device info for \(deviceId ?? "nil"): \(error.localizedDescription)", tag: "MuseService")
            return nil
        }
    }
    
    /// Get comprehensive device information for all available devices.
    public func getAllDeviceInfo() -> [[String: Any]] {
        do {
            return deviceRegistry.keys().compactMap { deviceId in
                guard let muse = deviceRegistry.get(deviceId) else { return nil }
                let batterySnapshot = batterySnapshots[deviceId]
                return deviceInfoMapper.buildComprehensive(muse, batterySnapshot: batterySnapshot)
            }
        } catch {
            MuseLogger.error("Error getting all device info: \(error.localizedDescription)", tag: "MuseService")
            return []
        }
    }
    
    // MARK: - Preset management (matching Kotlin API)
    
    /// Get current preset for a device.
    public func getCurrentPreset(deviceId: String?) -> String? {
        do {
            guard let deviceId = deviceId else {
                MuseLogger.warn("Device ID is nil in getCurrentPreset", tag: "MuseService")
                return nil
            }
            
            guard let muse = deviceRegistry.get(deviceId) else { return nil }
            // TODO: Get preset from Muse SDK
            return "PRESET_20" // Stub
        } catch {
            MuseLogger.error("Error getting current preset for device \(deviceId ?? "nil"): \(error.localizedDescription)", tag: "MuseService")
            return nil
        }
    }
    
    /// Set preset for a device.
    public func setPreset(deviceId: String?, presetName: String?) -> Bool {
        do {
            guard let deviceId = deviceId else {
                MuseLogger.warn("Device ID is nil in setPreset", tag: "MuseService")
                return false
            }
            
            guard let presetName = presetName else {
                MuseLogger.warn("Preset name is nil for device \(deviceId)", tag: "MuseService")
                return false
            }
            
            guard let muse = deviceRegistry.get(deviceId) else {
                MuseLogger.warn("Device not found: \(deviceId)", tag: "MuseService")
                return false
            }
            
            // TODO: Set preset using Muse SDK
            MuseLogger.debug("Successfully set preset \(presetName) for device \(deviceId)", tag: "MuseService")
            return true
        } catch {
            MuseLogger.error("Error setting preset \(presetName ?? "nil") for device \(deviceId ?? "nil"): \(error.localizedDescription)", tag: "MuseService")
            return false
        }
    }
    
    // MARK: - Callbacks Implementation
    
    public func onDeviceFound(_ device: IXNMuse) {
        // Implementation will be added
    }
    
    public func onDeviceLost(_ device: IXNMuse) {
        // Implementation will be added
    }
    
    public func onDeviceConnected(_ device: IXNMuse) {
        // Implementation will be added
    }
    
    public func onDeviceDisconnected(_ device: IXNMuse) {
        // Implementation will be added
    }
    
    public func onDataReceived(_ data: IXNMuseDataPacket, from device: IXNMuse) {
        // Implementation will be added
    }
    
    public func onArtifactReceived(_ artifact: IXNMuseArtifactPacket, from device: IXNMuse) {
        // Implementation will be added
    }
    
    public func onError(_ error: IXNError, from device: IXNMuse) {
        // Implementation will be added
    }
    
    // MARK: - Helper methods (matching Kotlin structure)
    
    /// Registers a data packet type listener for one or more devices.
    private func registerTypeForDevices(_ deviceId: String?, type: IXNMuseDataPacketType) -> Bool {
        do {
            let ids = deviceId == nil ? Array(deviceRegistry.keys()) : [deviceId!]
            if ids.isEmpty { return false }
            
            return ids.allSatisfy { id in
                guard let muse = deviceRegistry.get(id) else { return false }
                let map = dataListeners[id] ?? [:]
                if map[type] == nil {
                    let listener = DataListenerFactory.create(
                        deviceId: id,
                        type: type,
                        onData: { [weak self] deviceId, packetType, payload in
                            self?.handleDataPacket(deviceId: deviceId, packetType: packetType, payload: payload)
                        },
                        isConnected: { [weak self] deviceId in
                            // TODO: Check connection state properly
                            return true
                        }
                    )
                    muse.registerDataListener(listener, for: type)
                    dataListeners[id] = (dataListeners[id] ?? [:]).merging([type: listener]) { _, new in new }
                }
                return true
            }
        } catch {
            MuseLogger.error("Error registering type \(type.rawValue) for device(s) \(deviceId ?? "ALL"): \(error.localizedDescription)", tag: "MuseService")
            return false
        }
    }
    
    /// Unregisters a data packet type listener for one or more devices.
    private func unregisterTypeForDevices(_ deviceId: String?, type: IXNMuseDataPacketType) -> Bool {
        do {
            let ids = deviceId == nil ? Array(deviceRegistry.keys()) : [deviceId!]
            if ids.isEmpty { return false }
            
            return ids.allSatisfy { id in
                unregisterType(deviceId: id, type: type)
            }
        } catch {
            MuseLogger.error("Error unregistering type \(type.rawValue) for device(s) \(deviceId ?? "ALL"): \(error.localizedDescription)", tag: "MuseService")
            return false
        }
    }
    
    /// Unregisters a specific data packet type listener from a single device.
    private func unregisterType(deviceId: String, type: IXNMuseDataPacketType) -> Bool {
        do {
            guard let muse = deviceRegistry.get(deviceId) else { return false }
            guard let map = dataListeners[deviceId], let listener = map[type] else { return false }
            
            muse.unregisterDataListener(for: type)
            dataListeners[deviceId]?[type] = nil
            if dataListeners[deviceId]?.isEmpty == true {
                dataListeners[deviceId] = nil
            }
            return true
        } catch {
            MuseLogger.error("Error unregistering listener for \(type.rawValue) on \(deviceId): \(error.localizedDescription)", tag: "MuseService")
            return false
        }
    }
    
    /// Registers connection, error, and battery listeners for a specific device.
    private func registerDeviceListeners(deviceId: String, muse: IXNMuse) {
        do {
            let connectionListener = ConnectionListenerFactory.create(deviceId: deviceId) { [weak self] deviceId, muse in
                // TODO: Handle connection status changes
                self?.emitConnectionStatus(deviceId: deviceId, muse: muse)
            }
            
            let errorListener = ErrorListenerFactory.create(deviceId: deviceId) { [weak self] deviceId, code, info in
                // TODO: Handle errors
                self?.emitError(Constants.EventTypes.DEVICE_ERROR, error: code, details: info)
            }
            
            connectionListeners[deviceId] = connectionListener
            errorListeners[deviceId] = errorListener
            
            // TODO: Register listeners with Muse SDK
            // muse.registerConnectionListener(connectionListener)
            // muse.registerErrorListener(errorListener)
            
            // Register battery listener
            let batteryListener = DataListenerFactory.create(
                deviceId: deviceId,
                type: .battery,
                onData: { [weak self] deviceId, _, payload in
                    if let batteryLevel = payload["battery_level"] as? Double {
                        self?.batterySnapshots[deviceId] = batteryLevel
                        MuseLogger.debug("Updated battery snapshot for \(deviceId): \(batteryLevel)%", tag: "MuseService")
                    }
                },
                isConnected: { [weak self] deviceId in
                    // TODO: Check connection state properly
                    return true
                }
            )
            muse.registerDataListener(batteryListener, for: .battery)
            dataListeners[deviceId] = (dataListeners[deviceId] ?? [:]).merging([.battery: batteryListener]) { _, new in new }
            
        } catch {
            MuseLogger.error("Error registering listeners for \(deviceId): \(error.localizedDescription)", tag: "MuseService")
            unregisterDeviceListeners(deviceId: deviceId)
        }
    }
    
    /// Unregisters all data listeners for a specific device.
    private func unregisterDataListeners(deviceId: String) {
        do {
            guard let muse = deviceRegistry.get(deviceId) else { return }
            if let listeners = dataListeners[deviceId] {
                for (type, _) in listeners {
                    muse.unregisterDataListener(for: type)
                }
            }
        } catch {
            MuseLogger.error("Error unregistering data listeners for \(deviceId): \(error.localizedDescription)", tag: "MuseService")
        } finally {
            dataListeners.removeValue(forKey: deviceId)
        }
    }
    
    /// Unregisters all listeners for a specific device.
    private func unregisterDeviceListeners(deviceId: String) {
        do {
            // TODO: Unregister from Muse SDK
            // deviceRegistry.get(deviceId)?.unregisterAllListeners()
        } catch {
            MuseLogger.error("Error unregistering listeners on muse for \(deviceId): \(error.localizedDescription)", tag: "MuseService")
        } finally {
            connectionListeners.removeValue(forKey: deviceId)
            errorListeners.removeValue(forKey: deviceId)
            dataListeners.removeValue(forKey: deviceId)
        }
    }
    
    /// Performs complete cleanup for a specific device.
    private func cleanupDevice(deviceId: String) {
        do {
            // Cancel any pending connection timeout
            cancelConnectionTimeout(deviceId: deviceId)
            
            if let muse = deviceRegistry.get(deviceId) {
                // Emit DISCONNECTED state
                let info = deviceInfoMapper.build(muse, includeExtendedInfo: true)
                var updatedInfo = info
                updatedInfo["connectionState"] = Constants.ConnectionStates.DISCONNECTED
                emit(type: Constants.EventTypes.CONNECTION_STATUS, data: updatedInfo)
                
                unregisterDataListeners(deviceId: deviceId)
                unregisterDeviceListeners(deviceId: deviceId)
                
                // TODO: Disconnect from Muse SDK
                // if muse.connectionState == .connected {
                //     muse.disconnect()
                // }
                
                deviceRegistry.remove(deviceId)
                MuseLogger.debug("Cleaned up device \(deviceId)", tag: "MuseService")
            } else {
                // Emit unknown device disconnect to unblock UI
                emit(type: Constants.EventTypes.CONNECTION_STATUS, data: [
                    "id": deviceId,
                    "name": Constants.Defaults.UNKNOWN,
                    "address": deviceId,
                    "connectionState": Constants.ConnectionStates.DISCONNECTED,
                    "model": Constants.Defaults.UNKNOWN,
                    "firmwareVersion": Constants.Defaults.UNKNOWN
                ])
            }
            
            // Clean up tracking sets
            appInitiatedDisconnections.remove(deviceId)
        } catch {
            MuseLogger.error("Error cleaning up device \(deviceId): \(error.localizedDescription)", tag: "MuseService")
        }
    }
    
    /// Starts a connection timeout watchdog for a specific device.
    private func startConnectionTimeout(deviceId: String) {
        let timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(Constants.Connection.TIMEOUT_MS) / 1000.0, repeats: false) { [weak self] _ in
            MuseLogger.warn("Connection timeout for device \(deviceId)", tag: "MuseService")
            self?.unregisterDeviceListeners(deviceId: deviceId)
            self?.cleanupDevice(deviceId: deviceId)
            
            // Emit CONNECTION_ERROR with timeout details
            self?.emit(type: Constants.EventTypes.CONNECTION_ERROR, data: [
                Constants.ErrorPayload.CODE: Constants.ErrorCodes.CONNECT_TIMEOUT,
                Constants.ErrorPayload.MESSAGE: "Connection timeout for device \(deviceId)",
                Constants.ErrorPayload.OPERATION: Constants.Operations.CONNECT_OPERATION,
                Constants.ErrorPayload.DEVICE_ID: deviceId,
                Constants.ErrorPayload.TIMESTAMP: Int64(Date().timeIntervalSince1970 * 1000)
            ])
        }
        connectionTimeouts[deviceId] = timer
    }
    
    /// Cancels the connection timeout for a specific device.
    private func cancelConnectionTimeout(deviceId: String) {
        connectionTimeouts[deviceId]?.invalidate()
        connectionTimeouts.removeValue(forKey: deviceId)
    }
    
    /// Emits scan status events to the Flutter side.
    private func emitScanStatus(_ status: String, message: String) {
        emit(type: Constants.EventTypes.SCAN_STATUS, data: [
            "status": status,
            "timestamp": Int64(Date().timeIntervalSince1970 * 1000),
            "message": message
        ])
    }
    
    /// Emits connection status events to the Flutter side.
    private func emitConnectionStatus(deviceId: String, muse: IXNMuse) {
        let info = deviceInfoMapper.build(muse, includeExtendedInfo: true)
        emit(type: Constants.EventTypes.CONNECTION_STATUS, data: info)
        MuseLogger.debug("Connection status event sent for \(deviceId)", tag: "MuseService")
    }
    
    /// Emits error events to the Flutter side.
    private func emitError(_ type: String, error: String, details: String?) {
        var errorData: [String: Any] = [
            Constants.ErrorPayload.CODE: error,
            Constants.ErrorPayload.MESSAGE: error,
            Constants.ErrorPayload.OPERATION: operationForErrorType(type),
            Constants.ErrorPayload.TIMESTAMP: Int64(Date().timeIntervalSince1970 * 1000)
        ]
        if let details = details {
            errorData[Constants.ErrorPayload.DETAILS] = details
        }
        emit(type: type, data: errorData)
    }
    
    /// Maps error type to operation for error reporting.
    private func operationForErrorType(_ type: String) -> String {
        switch type {
        case Constants.EventTypes.SCAN_ERROR:
            return Constants.Operations.SCAN_OPERATION
        case Constants.EventTypes.CONNECTION_ERROR:
            return Constants.Operations.CONNECT_OPERATION
        case Constants.EventTypes.DISCOVERY_ERROR:
            return Constants.Operations.DISCOVERY_OPERATION
        case Constants.EventTypes.DEVICE_ERROR:
            return Constants.Operations.DEVICE_OPERATION
        default:
            return Constants.Operations.UNKNOWN_OPERATION
        }
    }
}

// MARK: - Callbacks Protocol Implementation
extension MuseService: Callbacks {
    public func initializeSdk(result: @escaping FlutterResult) {
        result(initialize())
    }
    
    public func startDeviceScan(result: @escaping FlutterResult) {
        result(startScan())
    }
    
    public func stopDeviceScan(result: @escaping FlutterResult) {
        result(stopScan())
    }
    
    public func scanDevices(result: @escaping FlutterResult) {
        // TODO: Remove this method for strict Kotlin parity
        result(FlutterMethodNotImplemented)
    }
    
    public func connectDevice(deviceId: String, result: @escaping FlutterResult) {
        result(connect(deviceId: deviceId))
    }
    
    public func disconnectDevice(deviceId: String?, result: @escaping FlutterResult) {
        result(disconnect(deviceId: deviceId))
    }
    
    public func startDataStream(deviceId: String, result: @escaping FlutterResult) {
        // TODO: Implement startDataStream in MuseService
        result(FlutterMethodNotImplemented)
    }
    
    public func stopDataStream(deviceId: String, result: @escaping FlutterResult) {
        // TODO: Implement stopDataStream in MuseService
        result(FlutterMethodNotImplemented)
    }
    
    public func startEeg(deviceId: String, result: @escaping FlutterResult) {
        result(startEeg(deviceId: deviceId))
    }
    
    public func stopEeg(deviceId: String, result: @escaping FlutterResult) {
        result(stopEeg(deviceId: deviceId))
    }
    
    public func startPpg(deviceId: String, result: @escaping FlutterResult) {
        result(startPpg(deviceId: deviceId))
    }
    
    public func stopPpg(deviceId: String, result: @escaping FlutterResult) {
        result(stopPpg(deviceId: deviceId))
    }
    
    public func startFnir(deviceId: String, result: @escaping FlutterResult) {
        result(startFnir(deviceId: deviceId))
    }
    
    public func stopFnir(deviceId: String, result: @escaping FlutterResult) {
        result(stopFnir(deviceId: deviceId))
    }
    
    public func startEegQuality(deviceId: String, result: @escaping FlutterResult) {
        result(startEegQuality(deviceId: deviceId))
    }
    
    public func stopEegQuality(deviceId: String, result: @escaping FlutterResult) {
        result(stopEegQuality(deviceId: deviceId))
    }
    
    public func startPpgQuality(deviceId: String, result: @escaping FlutterResult) {
        result(startPpgQuality(deviceId: deviceId))
    }
    
    public func stopPpgQuality(deviceId: String, result: @escaping FlutterResult) {
        result(stopPpgQuality(deviceId: deviceId))
    }
    
    public func startFnirQuality(deviceId: String, result: @escaping FlutterResult) {
        result(startFnirQuality(deviceId: deviceId))
    }
    
    public func stopFnirQuality(deviceId: String, result: @escaping FlutterResult) {
        result(stopFnirQuality(deviceId: deviceId))
    }
    
    public func startArtifacts(deviceId: String, result: @escaping FlutterResult) {
        result(startArtifacts(deviceId: deviceId))
    }
    
    public func stopArtifacts(deviceId: String, result: @escaping FlutterResult) {
        result(stopArtifacts(deviceId: deviceId))
    }
    
    public func startHsiPrecision(deviceId: String, result: @escaping FlutterResult) {
        result(startHsiPrecision(deviceId: deviceId))
    }
    
    public func stopHsiPrecision(deviceId: String, result: @escaping FlutterResult) {
        result(stopHsiPrecision(deviceId: deviceId))
    }
    
    public func startBandPowers(deviceId: String, result: @escaping FlutterResult) {
        result(startBandPowers(deviceId: deviceId))
    }
    
    public func stopBandPowers(deviceId: String, result: @escaping FlutterResult) {
        result(stopBandPowers(deviceId: deviceId))
    }
    
    public func startEegDerived(deviceId: String, result: @escaping FlutterResult) {
        result(startEegDerived(deviceId: deviceId))
    }
    
    public func stopEegDerived(deviceId: String, result: @escaping FlutterResult) {
        result(stopEegDerived(deviceId: deviceId))
    }
    
    public func startQuantization(deviceId: String, result: @escaping FlutterResult) {
        result(startQuantization(deviceId: deviceId))
    }
    
    public func stopQuantization(deviceId: String, result: @escaping FlutterResult) {
        result(stopQuantization(deviceId: deviceId))
    }
    
    public func getSupportedPresets(deviceId: String, result: @escaping FlutterResult) {
        // TODO: Remove this method for strict Kotlin parity
        result(FlutterMethodNotImplemented)
    }
    
    public func getCurrentPreset(deviceId: String, result: @escaping FlutterResult) {
        result(getCurrentPreset(deviceId: deviceId))
    }
    
    public func setPreset(deviceId: String, presetName: String, result: @escaping FlutterResult) {
        result(setPreset(deviceId: deviceId, presetName: presetName))
    }
    
    public func getDeviceInfo(deviceId: String?, result: @escaping FlutterResult) {
        result(getDeviceInfo(deviceId: deviceId))
    }
    
    public func getAllDeviceInfo(result: @escaping FlutterResult) {
        result(getAllDeviceInfo())
    }
}

// MARK: - EventEmitter Protocol
protocol EventEmitter {
    public func emitEvent(type: String, data: [String: Any])
    public func emit(type: String, data: [String: Any])
}

protocol EventEmitterEx: EventEmitter {
    public func emitEvent(event: AppEvent)
}