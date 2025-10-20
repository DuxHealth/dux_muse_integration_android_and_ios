import Foundation

/// Core service class for managing Muse device connections, data streaming, and device operations.
/// Handles device discovery, connection lifecycle, data listener registration, and quality monitoring.
/// Gets an EventEmitter object (dependency injection design pattern), for example a FlutterBridge.
///
/// - Parameters:
///   - emitter: The event emitter for sending events to Flutter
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
    private var errorListeners: [String: IXNMuseErrorListener] = [:]

    // Battery tracking (matching Kotlin structure)
    private var batterySnapshots: [String: Double] = [:]

    // Connection timeout tracking (matching Kotlin structure)
    private var connectionTimeouts: [String: Timer] = [:]

    // App-initiated disconnection tracking (matching Kotlin structure)
    private var appInitiatedDisconnections: Set<String> = []

    // Device discovery listener
    private var museListenerAdapter: MuseListenerAdapter?

    // Periodic discovery check timer (iOS-specific fix)
    private var discoveryTimer: Timer?

    init(emitter: EventEmitter?) {
        self.emitter = emitter
        self.deviceRegistry = DeviceRegistry()
        self.deviceInfoMapper = DeviceInfoMapper()
        self.permissionManager = PermissionManager()
        self.museManager = IXNMuseManagerIos.sharedManager()

        // Initialize device discovery listener and register on manager
        if let emitter = emitter {
            self.museListenerAdapter = MuseListenerAdapter(
                museService: self,
                deviceRegistry: self.deviceRegistry,
                deviceInfoMapper: self.deviceInfoMapper,
                emitter: emitter
            )
            if let listener = self.museListenerAdapter {
                // iOS provides a readwrite property on IXNMuseManagerIos
                museManager.museListener = listener
                print("MuseService: MuseListener set on MuseManager at \(Date())")
                MuseLogger.info("MuseListener set on MuseManager", tag: "MuseService")
            }
        }

        // Start the Muse SDK event loop (required for device discovery)
        // Note: IXNRunEventLoop() may not be available in this SDK version
        // The event loop should start automatically when startListening() is called

        // Keep default remove-from-list behavior; explicit retention call not available on this class signature

        // DataListenerFactory is stateless, no initialization needed
    }

    /// Sets the event emitter for this service.
    ///
    /// - Parameter emitter: The event emitter to use for sending events
    public func setEmitter(_ emitter: EventEmitter?) {
        self.emitter = emitter
    }

    /// Gets the MuseManager instance for device discovery
    ///
    /// - Returns: The MuseManager instance
    func getMuseManager() -> IXNMuseManagerIos? {
        return museManager
    }

    /// Gets the current initialization state
    ///
    /// - Returns: true if initialized, false otherwise
    func getInitializationState() -> Bool {
        return isInitialized
    }

    /// Gets the current scanning state
    ///
    /// - Returns: true if currently scanning, false otherwise
    func getScanningState() -> Bool {
        return isScanning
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
            let payload = EventPayloadMapper.mapToFlutterPayload(event)
            if let type = payload["type"] as? String, let data = payload["data"] as? [String: Any] {
                emit(type: type, data: data)
            }
        }
    }

    /// Maps Muse SDK packet types to our event types
    private func mapPacketTypeToEventType(_ packetType: IXNMuseDataPacketType) -> String {
        switch packetType {
        case .eeg:
            return "EEG"
        case .accelerometer:
            return "accelerometer"
        case .gyro:
            return "gyroscope"
        case .magnetometer:
            return "magnetometer"
        case .battery:
            return "BATTERY"
        case .drlRef:
            return "drs"
        case .quantization:
            return "QUANTIZATION"
        case .artifacts:
            return "ARTIFACTS"
        case .isGood:
            return "IS_GOOD"
        case .isPpgGood:
            return "IS_PPG_GOOD"
        case .isHeartGood:
            return "IS_HEART_GOOD"
        case .hsiPrecision:
            return "HSI_PRECISION"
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
        case .alphaScore:
            return "alphaSessionScore"
        case .betaScore:
            return "betaSessionScore"
        case .deltaScore:
            return "deltaSessionScore"
        case .thetaScore:
            return "thetaSessionScore"
        case .gammaScore:
            return "gammaSessionScore"
        case .hsi:
            return "alphaTheta"
        case .hsiPrecision:
            return "betaAlpha"
        case .hsiPrecision:
            return "gammaBeta"
        case .hsiPrecision:
            return "bandPower"
        case .hsiPrecision:
            return "jstn"
        case .hsiPrecision:
            return "jstnPpg"
        case .hsiPrecision:
            return "touchingForehead"
        case .droppedEeg:
            return "eegDroppedSamples"
        case .droppedAccelerometer:
            return "accelerometerDroppedSamples"
        case .droppedAccelerometer:
            return "gyroscopeDroppedSamples"
        case .droppedAccelerometer:
            return "magnetometerDroppedSamples"
        case .ppg:
            return "PPG"
        case .optics:
            return "OPTICS"
        case .droppedAccelerometer:
            return "ppgDroppedSamples"
        case .isPpgGood:
            return "isPpgGood"
        case .isHeartGood:
            return "isHeartGood"
        case .isHeartGood:
            return "heartRate"
        case .isHeartGood:
            return "heartRateVariability"
        case .isHeartGood:
            return "breathingRate"
        case .isHeartGood:
            return "sweat"
        case .cloudComputed:
            return "museElements"
        case .cloudComputed:
            return "museElementsDroppedSamples"
        case .cloudComputed:
            return "museElementsTimestamp"
        case .cloudComputed:
            return "museElementsVersion"
        @unknown default:
            return "UNKNOWN"
        }
    }

    // MARK: - Data Listener Registration

    /// Registers a data listener for the specified device and packet type.
    /// Matches Android MuseService.register() pattern exactly.
    public func register(deviceId: String, packetType: IXNMuseDataPacketType) {
        guard let device = deviceRegistry.getDevice(deviceId: deviceId) else {
            MuseLogger.warn(
                "Cannot register data listener: device not found: \(deviceId)", tag: "MuseService")
            return
        }

        // Create data listener using DataListenerFactory
        let dataListener = DataListenerFactory.create(
            deviceId: deviceId,
            type: packetType,
            onData: { [weak self] deviceId, packetType, payload in
                self?.handleDataPacket(deviceId: deviceId, packetType: packetType, payload: payload)
            },
            isConnected: { [weak self] deviceId in
                self?.deviceRegistry.isConnected(deviceId: deviceId) ?? false
            }
        )

        // Store listener for cleanup
        if dataListeners[deviceId] == nil {
            dataListeners[deviceId] = [:]
        }
        dataListeners[deviceId]?[packetType] = dataListener

        // Register with Muse SDK
        device.register(dataListener, type: packetType)

        MuseLogger.debug(
            "Registered data listener for device: \(deviceId), type: \(mapPacketTypeToEventType(packetType))",
            tag: "MuseService")
    }

    /// Unregisters a data listener for the specified device and packet type.
    /// Matches Android MuseService.unregisterDataListener() pattern exactly.
    public func unregisterDataListener(deviceId: String, packetType: IXNMuseDataPacketType) {
        guard let device = deviceRegistry.getDevice(deviceId: deviceId) else {
            MuseLogger.warn(
                "Cannot unregisterDataListener data listener: device not found: \(deviceId)",
                tag: "MuseService")
            return
        }

        // Remove from tracking
        dataListeners[deviceId]?[packetType] = nil
        if dataListeners[deviceId]?.isEmpty == true {
            dataListeners[deviceId] = nil
        }

        // Unregister from Muse SDK
        if let listener = dataListeners[deviceId]?[packetType] {
            device.unregisterDataListener(listener, type: packetType)
        }

        MuseLogger.debug(
            "Unregistered data listener for device: \(deviceId), type: \(mapPacketTypeToEventType(packetType))",
            tag: "MuseService")
    }

    /// Handles data packet received from DataListenerFactory.
    /// Matches Android MuseService.handleDataPacket() pattern exactly.
    private func handleDataPacket(
        deviceId: String, packetType: IXNMuseDataPacketType, payload: [String: Any]
    ) {
        print(
            "MuseService: handleDataPacket called for device: \(deviceId), type: \(packetType.rawValue)"
        )
        let eventType = mapPacketTypeToEventType(packetType)
        print("MuseService: Mapped packet type: \(eventType)")

        // Create DataPacket for typed emission
        let event = DataPacket(
            deviceId: deviceId,
            type: eventType,
            payload: payload,
            timestamp: Int64(Date().timeIntervalSince1970 * 1000)
        )

        print("MuseService: Emitting data packet event")
        // Emit using the same pattern as Android
        if emitter is EventEmitterEx {
            emitEvent(event: event)
        } else {
            emit(
                type: "dataPacket",
                data: [
                    "deviceId": deviceId,
                    "type": eventType,
                    "payload": payload,
                    "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000),
                ])
        }
        print("MuseService: Data packet event emitted successfully")
    }

    // MARK: - Core MuseService API (matching Kotlin)

    /// Initializes the Muse SDK and sets up the MuseManager instance.
    /// Must be called before any other operations can be performed.
    ///
    /// - Returns: true if initialization successful, false otherwise
    public func initialize() -> Bool {
        print("MuseService: initialize() called")
        do {
            if isInitialized {
                print("MuseService: Already initialized, returning true")
                return true
            }
            print("MuseService: Starting Muse SDK initialization...")
            // TODO: Initialize Muse SDK properly
            print("MuseService: Setting MuseManager on DeviceRegistry")
            deviceRegistry.setMuseManager(museManager)
            isInitialized = true
            print("MuseService: Initialization completed successfully")
            return true
        } catch {
            print("MuseService: Initialization failed with error: \(error.localizedDescription)")
            MuseLogger.error(
                "Failed to initialize Muse SDK: \(error.localizedDescription)", tag: "MuseService")
            isInitialized = false
            return false
        }
    }

    /// Starts scanning for available Muse devices in the vicinity.
    /// Begins listening for device advertisements and discovery events.
    ///
    /// - Returns: true if scanning started successfully, false otherwise
    public func startScan() -> Bool {
        print("MuseService: startScan() called")
        do {
            if !isInitialized {
                print("MuseService: Cannot start scan - SDK not initialized")
                MuseLogger.warn("Cannot start scan: SDK not initialized", tag: "MuseService")
                return false
            }
            if isScanning {
                print("MuseService: Scan already in progress")
                MuseLogger.warn("Scan already in progress", tag: "MuseService")
                return false
            }

            print("MuseService: Starting MuseManager listening...")
            MuseLogger.info("Starting MuseManager listening...", tag: "MuseService")

            // Start listening for Muse devices
            museManager.startListening()
            isScanning = true
            print("MuseService: MuseManager.startListening() called, isScanning set to true")
            emitScanStatus(Constants.ScanStatus.STARTED, message: "Device scanning started")

            // Emit immediate snapshot of any already-known devices
            print("MuseService: Emitting current discovered devices...")
            emitCurrentDiscoveredDevices(scanActive: true)

            // CRITICAL FIX: Periodically trigger museListChanged during scanning
            // iOS Muse SDK may not automatically call the listener, so we force periodic checks
            startPeriodicDiscoveryCheck()

            // Also do an immediate check after 1 second
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                print("MuseService: Checking for devices after 1 second...")
                if let self = self {
                    let discoveredMuses = self.museManager.getMuses()
                    print("MuseService: Found \(discoveredMuses.count) devices after 1 second")
                    // Always trigger museListChanged, even if no devices found (to update UI state)
                    print("MuseService: Triggering museListChanged...")
                    self.museListenerAdapter?.museListChanged()
                }
            }

            print("MuseService: Device scanning started successfully")
            MuseLogger.info("Started device scanning successfully", tag: "MuseService")
            return true
        } catch {
            print(
                "MuseService: Failed to start device scan with error: \(error.localizedDescription)"
            )
            MuseLogger.error(
                "Failed to start device scan: \(error.localizedDescription)", tag: "MuseService")
            emitError(
                Constants.EventTypes.SCAN_ERROR, error: "Failed to start device scan",
                details: error.localizedDescription)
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

            // Stop periodic discovery check timer
            stopPeriodicDiscoveryCheck()

            // Stop listening for Muse devices
            museManager.stopListening()
            isScanning = false
            emitScanStatus(Constants.ScanStatus.STOPPED, message: "Device scanning stopped")

            // Emit final snapshot to update UI state
            emitCurrentDiscoveredDevices(scanActive: false)

            MuseLogger.info("Stopped device scanning", tag: "MuseService")
            return true
        } catch {
            MuseLogger.error(
                "Failed to stop device scan: \(error.localizedDescription)", tag: "MuseService")
            emitError(
                Constants.EventTypes.SCAN_ERROR, error: "Failed to stop device scan",
                details: error.localizedDescription)
            return false
        }
    }

    /// Emits a deviceDiscovery event with the current list from MuseManager
    private func emitCurrentDiscoveredDevices(scanActive: Bool) {
        let discoveredMuses = museManager.getMuses()
        let deviceInfos = discoveredMuses.map { muse in
            return DeviceInfoMapper.build(muse, includeExtendedInfo: true)
        }
        emitEvent(
            type: "deviceDiscovery",
            data: [
                "devices": deviceInfos,
                "totalCount": deviceInfos.count,
                "scanActive": scanActive,
                "timestamp": Int64(Date().timeIntervalSince1970 * 1000),
            ])
    }

    /// Attempts to connect to a specific Muse device by its ID.
    /// Registers listeners and starts the connection process asynchronously.
    ///
    /// - Parameter deviceId: The unique identifier of the device to connect to
    /// - Returns: true if connection process started successfully, false otherwise
    public func connect(deviceId: String) -> Bool {
        print("MuseService: connect() called with deviceId: \(deviceId)")
        do {
            if !isInitialized {
                print("MuseService: Cannot connect - SDK not initialized")
                return false
            }

            print("MuseService: Getting/creating device from registry...")
            guard let muse = deviceRegistry.getOrCreate(deviceId) else {
                print("MuseService: Failed to get/create device from registry")
                return false
            }
            print("MuseService: Device obtained from registry successfully")

            // Check if already connected
            print("MuseService: Checking if device is already connected...")
            if muse.getConnectionState() == .connected {
                print("MuseService: Device is already connected, returning success")
                return true
            }
            print("MuseService: Device is not connected, proceeding with connection...")

            print("MuseService: Registering device listeners...")
            registerDeviceListeners(deviceId: deviceId, muse: muse)
            print("MuseService: Device listeners registered")

            // Start actual connection process
            print("MuseService: Starting actual connection to device...")
            print(
                "MuseService: Device connection state before runAsynchronously: \(muse.getConnectionState().rawValue)"
            )

            // Check if device is already connected
            if muse.getConnectionState() == .connected {
                print("MuseService: Device is already connected, emitting CONNECTED status")
                emitConnectionStatus(deviceId: deviceId, muse: muse)
                return true
            }

            muse.runAsynchronously()
            print("MuseService: Connection process started")
            print(
                "MuseService: Device connection state after runAsynchronously: \(muse.getConnectionState().rawValue)"
            )

            print("MuseService: Starting connection timeout...")
            startConnectionTimeout(deviceId: deviceId)
            print("MuseService: Connection timeout started")

            print("MuseService: Connection process initiated successfully")
            return true
        } catch {
            print(
                "MuseService: Failed to connect to device \(deviceId) with error: \(error.localizedDescription)"
            )
            MuseLogger.error(
                "Failed to connect to device \(deviceId): \(error.localizedDescription)",
                tag: "MuseService")
            unregisterDataListenerDeviceListeners(deviceId: deviceId)
            return false
        }
    }

    /// Disconnects from one or all connected devices.
    /// Marks disconnections as app-initiated to distinguish from unexpected disconnections.
    ///
    /// - Parameter deviceId: Specific device ID to disconnect, or nil to disconnect all devices
    /// - Returns: true if disconnection process started successfully, false otherwise
    // ... existing code ...
    public func disconnect(deviceId: String?) -> Bool {
        print("MuseService: disconnect() called with deviceId: \(deviceId ?? "nil")")
        do {
            if !isInitialized {
                print("MuseService: Cannot disconnect - SDK not initialized")
                return false
            }

            guard let deviceId = deviceId else {
                print("MuseService: No device ID provided for disconnection")
                return false
            }

            print("MuseService: Getting device from registry...")
            guard let muse = deviceRegistry.get(deviceId) else {
                print("MuseService: Device not found in registry for disconnection")
                return false
            }

            print("MuseService: Device found in registry, checking connection state...")
            let connectionState = muse.getConnectionState()
            print("MuseService: Current connection state: \(connectionState.rawValue)")

            if connectionState == .disconnected {
                print("MuseService: Device is already disconnected")
                return true
            }

            print("MuseService: Device is connected, proceeding with disconnection...")

            // CRITICAL FIX: Actually disconnect the device using Muse SDK
            print("MuseService: Calling muse.disconnect() to actually disconnect the device...")
            muse.disconnect()
            print("MuseService: muse.disconnect() called successfully")

            // Mark as app-initiated disconnection
            appInitiatedDisconnections.insert(deviceId)
            print("MuseService: Marked device as app-initiated disconnection")

            // Cancel any pending connection timeout
            cancelConnectionTimeout(deviceId: deviceId)
            print("MuseService: Cancelled connection timeout for device")

            // Clean up device listeners
            cleanupDevice(deviceId: deviceId)
            print("MuseService: Cleaned up device listeners")

            print("MuseService: Disconnection process completed successfully")
            return true
        } catch {
            print(
                "MuseService: Failed to disconnect device \(deviceId ?? "nil") with error: \(error.localizedDescription)"
            )
            MuseLogger.error(
                "Failed to disconnect device \(deviceId ?? "nil"): \(error.localizedDescription)",
                tag: "MuseService")
            return false
        }
    }

    // MARK: - Per-signal controls (matching Kotlin API)

    /// Starts EEG data streaming for specified device(s).
    public func startEeg(deviceId: String? = nil) -> Bool {
        print("MuseService: startEeg called for deviceId: \(deviceId ?? "nil")")
        MuseLogger.info("Starting EEG for device: \(deviceId ?? "all")", tag: "MuseService")
        let result = registerTypeForDevices(deviceId, type: .eeg)
        print("MuseService: startEeg result: \(result)")
        return result
    }

    /// Stops EEG data streaming for specified device(s).
    public func stopEeg(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .eeg)
    }

    /// Starts PPG data streaming for specified device(s).
    public func startPpg(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .ppg)
    }

    /// Stops PPG data streaming for specified device(s).
    public func stopPpg(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .ppg)
    }

    /// Starts fNIRS data streaming for specified device(s).
    public func startFnir(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .optics)
    }

    /// Stops fNIRS data streaming for specified device(s).
    public func stopFnir(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .optics)
    }

    /// Starts QUANTIZATION data streaming for specified device(s).
    public func startQuantization(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .quantization)
    }

    /// Stops QUANTIZATION data streaming for specified device(s).
    public func stopQuantization(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .quantization)
    }

    // MARK: - Quality measurement controls (matching Kotlin API)

    /// Start EEG quality measurement for specified device(s).
    public func startEegQuality(deviceId: String? = nil) -> Bool {
        print("MuseService: startEegQuality called for deviceId: \(deviceId ?? "nil")")
        let result = registerTypeForDevices(deviceId, type: .isGood)
        print("MuseService: startEegQuality result: \(result)")
        return result
    }

    /// Stop EEG quality measurement for specified device(s).
    public func stopEegQuality(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .isGood)
    }

    /// Start PPG quality measurement for specified device(s).
    public func startPpgQuality(deviceId: String? = nil) -> Bool {
        let ppgGood = registerTypeForDevices(deviceId, type: .isPpgGood)
        let heartGood = registerTypeForDevices(deviceId, type: .isHeartGood)
        return ppgGood && heartGood
    }

    /// Stop PPG quality measurement for specified device(s).
    public func stopPpgQuality(deviceId: String? = nil) -> Bool {
        let ppgGood = unregisterDataListenerTypeForDevices(deviceId, type: .isPpgGood)
        let heartGood = unregisterDataListenerTypeForDevices(deviceId, type: .isHeartGood)
        return ppgGood && heartGood
    }

    /// Start fNIRS quality measurement for specified device(s).
    public func startFnirQuality(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .artifacts)
    }

    /// Stop fNIRS quality measurement for specified device(s).
    public func stopFnirQuality(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .artifacts)
    }

    /// Start artifacts detection for specified device(s).
    public func startArtifacts(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .artifacts)
    }

    /// Stop artifacts detection for specified device(s).
    public func stopArtifacts(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .artifacts)
    }

    // MARK: - EEG-derived controls (matching Kotlin API)

    /// Start HSI precision measurement for specified device(s).
    public func startHsiPrecision(deviceId: String? = nil) -> Bool {
        return registerTypeForDevices(deviceId, type: .hsiPrecision)
    }

    /// Stop HSI precision measurement for specified device(s).
    public func stopHsiPrecision(deviceId: String? = nil) -> Bool {
        return unregisterDataListenerTypeForDevices(deviceId, type: .hsiPrecision)
    }

    /// Start band powers measurement for specified device(s).
    public func startBandPowers(deviceId: String? = nil) -> Bool {
        let types: [IXNMuseDataPacketType] = [
            .alphaAbsolute, .alphaRelative, .alphaScore,
            .betaAbsolute, .betaRelative, .betaScore,
            .deltaAbsolute, .deltaRelative, .deltaScore,
            .gammaAbsolute, .gammaRelative, .gammaScore,
            .thetaAbsolute, .thetaRelative, .thetaScore,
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
            .thetaAbsolute, .thetaRelative, .thetaScore,
        ]
        return types.allSatisfy { unregisterDataListenerTypeForDevices(deviceId, type: $0) }
    }

    /// Start other EEG-derived measurements for specified device(s).
    public func startEegDerived(deviceId: String? = nil) -> Bool {
        let types: [IXNMuseDataPacketType] = [
            .notchFilteredEeg, .varianceEeg, .varianceNotchFilteredEeg,
        ]
        return types.allSatisfy { registerTypeForDevices(deviceId, type: $0) }
    }

    /// Stop other EEG-derived measurements for specified device(s).
    public func stopEegDerived(deviceId: String? = nil) -> Bool {
        let types: [IXNMuseDataPacketType] = [
            .notchFilteredEeg, .varianceEeg, .varianceNotchFilteredEeg,
        ]
        return types.allSatisfy { unregisterDataListenerTypeForDevices(deviceId, type: $0) }
    }

    // MARK: - Device information (matching Kotlin API)

    /// Get comprehensive device information for a specific device.
    public func getDeviceInfo(deviceId: String?) -> [String: Any]? {
        do {
            if let deviceId = deviceId {
                guard let muse = deviceRegistry.get(deviceId) else { return nil }
                let batterySnapshot = batterySnapshots[deviceId]
                return DeviceInfoMapper.buildComprehensive(muse, batterySnapshot: batterySnapshot)
            } else {
                // Return first available device if no specific ID
                let devices = deviceRegistry.keys()
                if let firstDeviceId = devices.first,
                    let firstDevice = deviceRegistry.get(firstDeviceId)
                {
                    let batterySnapshot = batterySnapshots[firstDeviceId]
                    return DeviceInfoMapper.buildComprehensive(
                        firstDevice, batterySnapshot: batterySnapshot)
                }
                return nil
            }
        } catch {
            MuseLogger.error(
                "Error getting device info for \(deviceId ?? "nil"): \(error.localizedDescription)",
                tag: "MuseService")
            return nil
        }
    }

    /// Get comprehensive device information for all available devices.
    public func getAllDeviceInfo() -> [[String: Any]] {
        do {
            return deviceRegistry.keys().compactMap { deviceId in
                guard let muse = deviceRegistry.get(deviceId) else { return nil }
                let batterySnapshot = batterySnapshots[deviceId]
                return DeviceInfoMapper.buildComprehensive(muse, batterySnapshot: batterySnapshot)
            }
        } catch {
            MuseLogger.error(
                "Error getting all device info: \(error.localizedDescription)", tag: "MuseService")
            return []
        }
    }

    /// Get current preset for a device.
    /// Retrieves the currently active preset configuration from the device.
    ///
    /// - Parameter deviceId: The device ID to get preset for
    /// - Returns: Current preset name or nil if not available
    public func getCurrentPreset(deviceId: String?) -> String? {
        do {
            guard let deviceId = deviceId else {
                MuseLogger.warn("Device ID is nil in getCurrentPreset", tag: "MuseService")
                return nil
            }

            guard let muse = deviceRegistry.get(deviceId) else {
                MuseLogger.warn("Device not found: \(deviceId)", tag: "MuseService")
                return nil
            }

            // Read preset from muse configuration and convert to string
            let config = muse.getConfiguration()
            let preset = config?.getPreset()
            return convertPresetEnumToString(preset)
        } catch {
            MuseLogger.error(
                "Error getting current preset for device \(deviceId ?? "nil"): \(error.localizedDescription)",
                tag: "MuseService")
            return nil
        }
    }

    /// Set preset for a device.
    /// Applies a specific preset configuration to the device based on preset name.
    ///
    /// - Parameters:
    ///   - deviceId: The device ID to set preset for
    ///   - presetName: The name of the preset to apply
    /// - Returns: true if preset was set successfully, false otherwise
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

            let preset = convertPresetNameToEnum(presetName)
            guard let presetEnum = preset else {
                MuseLogger.warn("Invalid preset name: \(presetName)", tag: "MuseService")
                return false
            }

            muse.setPreset(presetEnum)
            MuseLogger.debug(
                "Successfully set preset \(presetName) for device \(deviceId)", tag: "MuseService")
            return true
        } catch {
            MuseLogger.error(
                "Error setting preset \(presetName ?? "nil") for device \(deviceId ?? "nil"): \(error.localizedDescription)",
                tag: "MuseService")
            return false
        }
    }

    /// Converts preset name string to IXNMusePreset enum value.
    /// This is a minimal mapping for native preset operations.
    ///
    /// - Parameter presetName: The preset name (e.g., "PRESET_20", "PRESET_21")
    /// - Returns: IXNMusePreset enum value or nil if not found
    private func convertPresetNameToEnum(_ presetName: String) -> IXNMusePreset? {
        // Map common preset names to iOS Muse SDK enum values
        switch presetName.uppercased() {
        case "PRESET_10":
            return .preset10
        case "PRESET_12":
            return .preset12
        case "PRESET_14":
            return .preset14
        case "PRESET_20":
            return .preset20
        case "PRESET_21":
            return .preset21
        case "PRESET_22":
            return .preset22
        case "PRESET_23":
            return .preset23
        case "PRESET_31":
            return .preset31
        case "PRESET_32":
            return .preset32
        case "PRESET_50":
            return .preset50
        case "PRESET_51":
            return .preset51
        case "PRESET_52":
            return .preset52
        case "PRESET_53":
            return .preset53
        case "PRESET_54":
            return .preset54
        case "PRESET_55":
            return .preset55
        case "PRESET_60":
            return .preset60
        case "PRESET_61":
            return .preset61
        case "PRESET_63":
            return .preset63
        case "PRESET_AB":
            return .presetAb
        case "PRESET_AD":
            return .presetAd
        
        // MS_03 (Muse S 2025) specific presets
        case "PRESET_1021":
            return .preset1021
        case "PRESET_1022":
            return .preset1022
        case "PRESET_1023":
            return .preset1023
        case "PRESET_1024":
            return .preset1024
        case "PRESET_1025":
            return .preset1025
        case "PRESET_1026":
            return .preset1026
        case "PRESET_1027":
            return .preset1027
        case "PRESET_1028":
            return .preset1028
        case "PRESET_1029":
            return .preset1029
        case "PRESET_102A":
            return .preset102A
        case "PRESET_1031":
            return .preset1031
        case "PRESET_1032":
            return .preset1032
        case "PRESET_1033":
            return .preset1033
        case "PRESET_1034":
            return .preset1034
        case "PRESET_1035":
            return .preset1035
        case "PRESET_1036":
            return .preset1036
        case "PRESET_1041":
            return .preset1041
        case "PRESET_1042":
            return .preset1042
        case "PRESET_1043":
            return .preset1043
        case "PRESET_1044":
            return .preset1044
        case "PRESET_1045":
            return .preset1045
        case "PRESET_1046":
            return .preset1046
        
        default:
            MuseLogger.warn("Unknown preset name: \(presetName)", tag: "MuseService")
            return nil
        }
    }

    /// Converts IXNMusePreset enum value to string representation.
    ///
    /// - Parameter preset: The preset enum value
    /// - Returns: String representation of the preset (e.g., "PRESET_20", "PRESET_21")
    private func convertPresetEnumToString(_ preset: IXNMusePreset?) -> String? {
        guard let preset = preset else { return nil }

        switch preset {
        case .preset10:
            return "PRESET_10"
        case .preset12:
            return "PRESET_12"
        case .preset14:
            return "PRESET_14"
        case .preset20:
            return "PRESET_20"
        case .preset21:
            return "PRESET_21"
        case .preset22:
            return "PRESET_22"
        case .preset23:
            return "PRESET_23"
        case .preset31:
            return "PRESET_31"
        case .preset32:
            return "PRESET_32"
        case .preset50:
            return "PRESET_50"
        case .preset51:
            return "PRESET_51"
        case .preset52:
            return "PRESET_52"
        case .preset53:
            return "PRESET_53"
        case .preset54:
            return "PRESET_54"
        case .preset55:
            return "PRESET_55"
        case .preset60:
            return "PRESET_60"
        case .preset61:
            return "PRESET_61"
        case .preset63:
            return "PRESET_63"
        case .presetAb:
            return "PRESET_AB"
        case .presetAd:
            return "PRESET_AD"
        
        // MS_03 (Muse S 2025) specific presets
        case .preset1021:
            return "PRESET_1021"
        case .preset1022:
            return "PRESET_1022"
        case .preset1023:
            return "PRESET_1023"
        case .preset1024:
            return "PRESET_1024"
        case .preset1025:
            return "PRESET_1025"
        case .preset1026:
            return "PRESET_1026"
        case .preset1027:
            return "PRESET_1027"
        case .preset1028:
            return "PRESET_1028"
        case .preset1029:
            return "PRESET_1029"
        case .preset102A:
            return "PRESET_102A"
        case .preset1031:
            return "PRESET_1031"
        case .preset1032:
            return "PRESET_1032"
        case .preset1033:
            return "PRESET_1033"
        case .preset1034:
            return "PRESET_1034"
        case .preset1035:
            return "PRESET_1035"
        case .preset1036:
            return "PRESET_1036"
        case .preset1041:
            return "PRESET_1041"
        case .preset1042:
            return "PRESET_1042"
        case .preset1043:
            return "PRESET_1043"
        case .preset1044:
            return "PRESET_1044"
        case .preset1045:
            return "PRESET_1045"
        case .preset1046:
            return "PRESET_1046"
        
        @unknown default:
            MuseLogger.warn("Unknown preset enum value: \(preset.rawValue)", tag: "MuseService")
            return nil
        }
    }

    // MARK: - FlutterResult callback methods (matching Kotlin API)

    /// Get current preset for a device with Flutter result callback.
    public func getCurrentPreset(deviceId: String?, result: @escaping FlutterResult) {
        let preset = getCurrentPreset(deviceId: deviceId)
        if let preset = preset {
            result(preset)
        } else {
            result(
                FlutterError(
                    code: Constants.ErrorCodes.DEVICE_NOT_FOUND,
                    message: "Device not found or no preset set",
                    details: nil
                ))
        }
    }

    /// Set preset for a device with Flutter result callback.
    public func setPreset(deviceId: String?, presetName: String?, result: @escaping FlutterResult) {
        guard let presetName = presetName else {
            result(
                FlutterError(
                    code: Constants.ErrorCodes.INVALID_ARGUMENT,
                    message: "Preset name is required",
                    details: nil
                ))
            return
        }

        let success = setPreset(deviceId: deviceId, presetName: presetName)
        if success {
            result(true)
        } else {
            result(
                FlutterError(
                    code: Constants.ErrorCodes.DEVICE_ERROR_GENERIC,
                    message: "Failed to set preset \(presetName)",
                    details: nil
                ))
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
        print(
            "MuseService: registerTypeForDevices called for deviceId: \(deviceId ?? "nil"), type: \(type.rawValue)"
        )
        do {
            let ids = deviceId == nil ? Array(deviceRegistry.keys()) : [deviceId!]
            print("MuseService: Device IDs to register: \(ids)")
            if ids.isEmpty {
                print("MuseService: No device IDs found")
                return false
            }

            return ids.allSatisfy { id in
                print("MuseService: Processing device ID: \(id)")
                print("MuseService: Available devices in registry: \(deviceRegistry.keys())")
                guard let muse = deviceRegistry.get(id) else {
                    print("MuseService: Device not found in registry: \(id)")
                    print("MuseService: Registry contents: \(deviceRegistry.keys())")
                    return false
                }
                print("MuseService: Device found in registry: \(id)")
                let map = dataListeners[id] ?? [:]
                if map[type] == nil {
                    print(
                        "MuseService: Creating data listener for device: \(id), type: \(type.rawValue)"
                    )
                    let listener = DataListenerFactory.create(
                        deviceId: id,
                        type: type,
                        onData: { [weak self] deviceId, packetType, payload in
                            print(
                                "MuseService: Data received for device: \(deviceId), type: \(packetType.rawValue)"
                            )
                            self?.handleDataPacket(
                                deviceId: deviceId, packetType: packetType, payload: payload)
                        },
                        isConnected: { [weak self] deviceId in
                            // TODO: Check connection state properly
                            return true
                        }
                    )
                    muse.register(listener, type: type)
                    print("MuseService: Registered listener with Muse SDK for device: \(id)")
                    dataListeners[id] = (dataListeners[id] ?? [:]).merging([type: listener]) {
                        _, new in new
                    }
                } else {
                    print(
                        "MuseService: Listener already exists for device: \(id), type: \(type.rawValue)"
                    )
                }
                return true
            }
        } catch {
            print("MuseService: Error in registerTypeForDevices: \(error.localizedDescription)")
            MuseLogger.error(
                "Error registering type \(type.rawValue) for device(s) \(deviceId ?? "ALL"): \(error.localizedDescription)",
                tag: "MuseService")
            return false
        }
    }

    /// Unregisters a data packet type listener for one or more devices.
    private func unregisterDataListenerTypeForDevices(
        _ deviceId: String?, type: IXNMuseDataPacketType
    ) -> Bool {
        do {
            let ids = deviceId == nil ? Array(deviceRegistry.keys()) : [deviceId!]
            if ids.isEmpty { return false }

            return ids.allSatisfy { id in
                unregisterDataListenerType(deviceId: id, type: type)
            }
        } catch {
            MuseLogger.error(
                "Error unregisterDataListenering type \(type.rawValue) for device(s) \(deviceId ?? "ALL"): \(error.localizedDescription)",
                tag: "MuseService")
            return false
        }
    }

    /// Unregisters a specific data packet type listener from a single device.
    private func unregisterDataListenerType(deviceId: String, type: IXNMuseDataPacketType) -> Bool {
        do {
            guard let muse = deviceRegistry.get(deviceId) else { return false }
            guard let map = dataListeners[deviceId], let listener = map[type] else { return false }

            muse.unregisterDataListener(listener, type: type)
            dataListeners[deviceId]?[type] = nil
            if dataListeners[deviceId]?.isEmpty == true {
                dataListeners[deviceId] = nil
            }
            return true
        } catch {
            MuseLogger.error(
                "Error unregisterDataListenering listener for \(type.rawValue) on \(deviceId): \(error.localizedDescription)",
                tag: "MuseService")
            return false
        }
    }

    /// Registers connection, error, and battery listeners for a specific device.
    private func registerDeviceListeners(deviceId: String, muse: IXNMuse) {
        print("MuseService: registerDeviceListeners() called for deviceId: \(deviceId)")
        do {
            print("MuseService: Creating connection listener...")
            // Use ConnectionListenerAdapter for proper event emission
            let connectionListener = ConnectionListenerAdapter(
                museService: self,
                deviceRegistry: self.deviceRegistry,
                deviceInfoMapper: self.deviceInfoMapper,
                emitter: self.emitter!
            )

            print("MuseService: Creating error listener...")
            let errorListener = ErrorListenerFactory.create(deviceId: deviceId) {
                [weak self] deviceId, code, info in
                print(
                    "MuseService: Error listener callback triggered for deviceId: \(deviceId), code: \(code)"
                )
                // TODO: Handle errors
                self?.emitError(Constants.EventTypes.DEVICE_ERROR, error: code, details: info)
            }

            print("MuseService: Storing listeners in maps...")
            connectionListeners[deviceId] = connectionListener
            errorListeners[deviceId] = errorListener

            // Register listeners with Muse SDK
            print("MuseService: Registering connection and error listeners with Muse SDK...")
            muse.register(connectionListener)
            muse.register(errorListener)
            print("MuseService: Connection and error listeners registered with Muse SDK")

            // Register battery listener
            print("MuseService: Creating and registering battery listener...")
            let batteryListener = DataListenerFactory.create(
                deviceId: deviceId,
                type: .battery,
                onData: { [weak self] deviceId, _, payload in
                    if let batteryLevel = payload["battery_level"] as? Double {
                        self?.batterySnapshots[deviceId] = batteryLevel
                        print(
                            "MuseService: Updated battery snapshot for \(deviceId): \(batteryLevel)%"
                        )
                        MuseLogger.debug(
                            "Updated battery snapshot for \(deviceId): \(batteryLevel)%",
                            tag: "MuseService")
                    }
                },
                isConnected: { [weak self] deviceId in
                    // TODO: Check connection state properly
                    return true
                }
            )
            muse.register(batteryListener, type: .battery)
            dataListeners[deviceId] = (dataListeners[deviceId] ?? [:]).merging([
                .battery: batteryListener
            ]) { _, new in new }
            print("MuseService: Battery listener registered successfully")

            print(
                "MuseService: All device listeners registered successfully for deviceId: \(deviceId)"
            )
        } catch {
            print(
                "MuseService: Error registering listeners for \(deviceId): \(error.localizedDescription)"
            )
            MuseLogger.error(
                "Error registering listeners for \(deviceId): \(error.localizedDescription)",
                tag: "MuseService")
            unregisterDataListenerDeviceListeners(deviceId: deviceId)
        }
    }

    /// Unregisters all data listeners for a specific device.
    private func unregisterDataListeners(deviceId: String) {
        do {
            guard let muse = deviceRegistry.get(deviceId) else { return }
            if let listeners = dataListeners[deviceId] {
                for (type, _) in listeners {
                    if let listener = dataListeners[deviceId]?[type] {
                        muse.unregisterDataListener(listener, type: type)
                    }
                }
            }
        } catch {
            MuseLogger.error(
                "Error unregisterDataListenering data listeners for \(deviceId): \(error.localizedDescription)",
                tag: "MuseService")
        }
        dataListeners.removeValue(forKey: deviceId)
    }

    /// Unregisters all listeners for a specific device.
    private func unregisterDataListenerDeviceListeners(deviceId: String) {
        do {
            // TODO: Unregister from Muse SDK
            // deviceRegistry.get(deviceId)?.unregisterDataListenerAllListeners()
        } catch {
            MuseLogger.error(
                "Error unregisterDataListenering listeners on muse for \(deviceId): \(error.localizedDescription)",
                tag: "MuseService")
        }
        connectionListeners.removeValue(forKey: deviceId)
        errorListeners.removeValue(forKey: deviceId)
        dataListeners.removeValue(forKey: deviceId)
    }

    /// Performs complete cleanup for a specific device.
    private func cleanupDevice(deviceId: String) {
        print("MuseService: cleanupDevice() called for deviceId: \(deviceId)")
        do {
            // Cancel any pending connection timeout
            print("MuseService: Canceling connection timeout...")
            cancelConnectionTimeout(deviceId: deviceId)

            if let muse = deviceRegistry.get(deviceId) {
                print("MuseService: Device found in registry, cleaning up...")
                // Emit DISCONNECTED state
                let info = DeviceInfoMapper.build(muse, includeExtendedInfo: true)
                var updatedInfo = info
                updatedInfo["connectionState"] = Constants.ConnectionStates.DISCONNECTED
                print("MuseService: Emitting DISCONNECTED status...")
                emit(type: Constants.EventTypes.CONNECTION_STATUS, data: updatedInfo)

                print("MuseService: Unregistering data listeners...")
                unregisterDataListeners(deviceId: deviceId)
                unregisterDataListenerDeviceListeners(deviceId: deviceId)

                // TODO: Disconnect from Muse SDK
                // if muse.connectionState == .connected {
                //     muse.disconnect()
                // }
                print("MuseService: SDK disconnection TODO")

                print("MuseService: Removing device from registry...")
                deviceRegistry.remove(deviceId)
                MuseLogger.debug("Cleaned up device \(deviceId)", tag: "MuseService")
                print("MuseService: Device cleaned up successfully")
            } else {
                print(
                    "MuseService: Device not found in registry, emitting unknown device disconnect..."
                )
                // Emit unknown device disconnect to unblock UI
                emit(
                    type: Constants.EventTypes.CONNECTION_STATUS,
                    data: [
                        "id": deviceId,
                        "name": Constants.Defaults.UNKNOWN,
                        "address": deviceId,
                        "connectionState": Constants.ConnectionStates.DISCONNECTED,
                        "model": Constants.Defaults.UNKNOWN,
                        "firmwareVersion": Constants.Defaults.UNKNOWN,
                    ])
                print("MuseService: Unknown device disconnect event emitted")
            }

            // Clean up tracking sets
            print("MuseService: Cleaning up tracking sets...")
            appInitiatedDisconnections.remove(deviceId)
            print("MuseService: Cleanup completed for deviceId: \(deviceId)")
        } catch {
            print(
                "MuseService: Error cleaning up device \(deviceId): \(error.localizedDescription)")
            MuseLogger.error(
                "Error cleaning up device \(deviceId): \(error.localizedDescription)",
                tag: "MuseService")
        }
    }

    /// Starts a connection timeout watchdog for a specific device.
    private func startConnectionTimeout(deviceId: String) {
        print("MuseService: startConnectionTimeout() called for deviceId: \(deviceId)")
        let timeoutInterval = TimeInterval(Constants.Connection.TIMEOUT_MS) / 1000.0
        print("MuseService: Setting timeout interval to \(timeoutInterval) seconds")

        let timer = Timer.scheduledTimer(withTimeInterval: timeoutInterval, repeats: false) {
            [weak self] _ in
            print("MuseService: Connection timeout triggered for deviceId: \(deviceId)")
            MuseLogger.warn("Connection timeout for device \(deviceId)", tag: "MuseService")
            self?.unregisterDataListenerDeviceListeners(deviceId: deviceId)
            self?.cleanupDevice(deviceId: deviceId)

            // Emit CONNECTION_ERROR with timeout details
            self?.emit(
                type: Constants.EventTypes.CONNECTION_ERROR,
                data: [
                    Constants.ErrorPayload.CODE: Constants.ErrorCodes.CONNECT_TIMEOUT,
                    Constants.ErrorPayload.MESSAGE: "Connection timeout for device \(deviceId)",
                    Constants.ErrorPayload.OPERATION: Constants.Operations.CONNECT_OPERATION,
                    Constants.ErrorPayload.DEVICE_ID: deviceId,
                    Constants.ErrorPayload.TIMESTAMP: Int64(Date().timeIntervalSince1970 * 1000),
                ])
            print("MuseService: Connection timeout error event emitted")
        }
        connectionTimeouts[deviceId] = timer
        print("MuseService: Connection timeout timer started and stored for deviceId: \(deviceId)")
    }

    /// Cancels the connection timeout for a specific device.
    private func cancelConnectionTimeout(deviceId: String) {
        print("MuseService: Cancelling connection timeout for deviceId: \(deviceId)")
        connectionTimeouts[deviceId]?.invalidate()
        connectionTimeouts.removeValue(forKey: deviceId)
        print("MuseService: Connection timeout cancelled for deviceId: \(deviceId)")
    }

    /// Public method to cancel connection timeout (called from ConnectionListenerAdapter)
    public func cancelConnectionTimeoutForDevice(deviceId: String) {
        cancelConnectionTimeout(deviceId: deviceId)
    }

    /// Emits scan status events to the Flutter side.
    private func emitScanStatus(_ status: String, message: String) {
        emit(
            type: Constants.EventTypes.SCAN_STATUS,
            data: [
                "status": status,
                "timestamp": Int64(Date().timeIntervalSince1970 * 1000),
                "message": message,
            ])
    }

    /// Emits connection status events to the Flutter side.
    private func emitConnectionStatus(deviceId: String, muse: IXNMuse) {
        let info = DeviceInfoMapper.build(muse, includeExtendedInfo: true)
        emit(type: Constants.EventTypes.CONNECTION_STATUS, data: info)
        MuseLogger.debug("Connection status event sent for \(deviceId)", tag: "MuseService")
    }

    /// Emits error events to the Flutter side.
    private func emitError(_ type: String, error: String, details: String?) {
        var errorData: [String: Any] = [
            Constants.ErrorPayload.CODE: error,
            Constants.ErrorPayload.MESSAGE: error,
            Constants.ErrorPayload.OPERATION: operationForErrorType(type),
            Constants.ErrorPayload.TIMESTAMP: Int64(Date().timeIntervalSince1970 * 1000),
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

    // MARK: - Callbacks Protocol Implementation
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
        MuseLogger.info("Scanning devices", tag: "MuseService")

        // Get currently discovered devices
        let discoveredMuses = museManager.getMuses()
        let deviceInfos = discoveredMuses.map { muse in
            return DeviceInfoMapper.build(muse, includeExtendedInfo: true)
        }

        MuseLogger.info("Found \(deviceInfos.count) devices", tag: "MuseService")
        result(deviceInfos)
    }

    public func connectDevice(deviceId: String, result: @escaping FlutterResult) {
        result(connect(deviceId: deviceId))
    }

    public func disconnectDevice(deviceId: String?, result: @escaping FlutterResult) {
        result(disconnect(deviceId: deviceId))
    }

    public func startDataStream(deviceId: String, result: @escaping FlutterResult) {
        executeDataStreamingOperation(deviceId: deviceId, result: result, enable: true)
    }

    public func stopDataStream(deviceId: String, result: @escaping FlutterResult) {
        executeDataStreamingOperation(deviceId: deviceId, result: result, enable: false)
    }

    /// Executes data streaming operations (start/stop) for devices.
    /// Handles both single device and all-device operations with proper validation.
    /// Matches Android executeDataStreamingOperation() pattern exactly.
    private func executeDataStreamingOperation(
        deviceId: String,
        result: @escaping FlutterResult,
        enable: Bool
    ) {
        let operation =
            enable
            ? Constants.Operations.START_DATA_STREAMING : Constants.Operations.STOP_DATA_STREAMING
        let action = enable ? Constants.ScanStatus.STARTED : Constants.ScanStatus.STOPPED

        // Check if SDK is initialized
        guard isInitialized else {
            MuseLogger.warn("Cannot \(operation): SDK not initialized", tag: "MuseService")
            result(
                FlutterError(
                    code: "SDK_NOT_INITIALIZED",
                    message: "SDK not initialized",
                    details: nil
                ))
            return
        }

        do {
            // Get all discovered devices (matching Android museManager.getMuses())
            let muses: [IXNMuse] = museManager.getMuses()

            // Find the specific device (matching Android muses.find { it.macAddress == deviceId })
            var device: IXNMuse?
            for muse in muses {
                if muse.getMacAddress() == deviceId {
                    device = muse
                    break
                }
            }

            guard let foundDevice = device else {
                MuseLogger.warn("Device \(deviceId) not found", tag: "MuseService")
                result(
                    FlutterError(
                        code: "DEVICE_NOT_FOUND",
                        message: "Device \(deviceId) not found",
                        details: nil
                    ))
                return
            }

            // Check if device is connected (matching Android connectionState check)
            guard foundDevice.getConnectionState() == .connected else {
                MuseLogger.warn("Device \(deviceId) is not connected", tag: "MuseService")
                result(
                    FlutterError(
                        code: "DEVICE_NOT_CONNECTED",
                        message: "Device \(deviceId) is not connected",
                        details: nil
                    ))
                return
            }

            // Enable/disable data transmission (matching Android device.enableDataTransmission(enable))
            foundDevice.enableDataTransmission(enable)

            MuseLogger.info("Data streaming \(action) on device \(deviceId)", tag: "MuseService")
            result(true)

        } catch {
            MuseLogger.error(
                "Failed to \(operation): \(error.localizedDescription)", tag: "MuseService")
            result(
                FlutterError(
                    code: "STREAMING_ERROR",
                    message: "Failed to \(operation)",
                    details: error.localizedDescription
                ))
        }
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

    // MARK: - Discovery Timer Methods (iOS-specific fixes)

    /// Starts periodic discovery check to ensure devices appear during scanning
    private func startPeriodicDiscoveryCheck() {
        print("MuseService: Starting periodic discovery check...")
        stopPeriodicDiscoveryCheck()  // Stop any existing timer

        // Check every 2 seconds during scanning
        discoveryTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) {
            [weak self] _ in
            guard let self = self, self.isScanning else { return }

            print("MuseService: Periodic discovery check - triggering museListChanged...")
            self.museListenerAdapter?.museListChanged()
        }
        print("MuseService: Periodic discovery check timer started")
    }

    /// Stops periodic discovery check
    private func stopPeriodicDiscoveryCheck() {
        print("MuseService: Stopping periodic discovery check...")
        discoveryTimer?.invalidate()
        discoveryTimer = nil
        print("MuseService: Periodic discovery check timer stopped")
    }
}

// MARK: - EventEmitter Protocol
public protocol EventEmitter {
    func emitEvent(type: String, data: [String: Any])
    func emit(type: String, data: [String: Any])
}

public protocol EventEmitterEx: EventEmitter {
    func emitEvent(event: AppEvent)
}
