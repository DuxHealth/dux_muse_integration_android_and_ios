import Flutter
import Foundation
import UIKit

/// Handles Flutter platform channel communication for Muse SDK operations on iOS.
/// 
/// This class implements the bridge between Flutter and the native iOS Muse SDK,
/// providing the same interface as the Android implementation. It manages device
/// discovery, connection lifecycle, signal acquisition, and real-time data streaming.
class MuseChannelHandler: NSObject, FlutterStreamHandler {
    
    // MARK: - Properties
    
    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private var eventSink: FlutterEventSink?
    
    // Muse SDK components
    private let museManager: IXNMuseManagerIos
    private var discoveredMuses: [String: IXNMuse] = [:]
    private var connectedMuses: [String: IXNMuse] = [:]
    private var isScanning = false
    
    // Data streaming state
    private var isDataStreaming = false
    private var activeSignals: Set<String> = []
    
    // MARK: - Initialization
    
    init(messenger: FlutterBinaryMessenger) {
        self.methodChannel = FlutterMethodChannel(name: "muse_methods", binaryMessenger: messenger)
        self.eventChannel = FlutterEventChannel(name: "muse_events", binaryMessenger: messenger)
        
        // Initialize Muse manager
        guard let manager = IXNMuseManagerIos.sharedManager() else {
            fatalError("Failed to initialize Muse manager")
        }
        self.museManager = manager
        
        super.init()
        
        setupMethodChannel()
        eventChannel.setStreamHandler(self)
        
        // Start the Muse SDK event loop
        IXNRunEventLoop()
    }
    
    // MARK: - Method Channel Setup
    
    private func setupMethodChannel() {
        methodChannel.setMethodCallHandler { [weak self] (call, result) in
            self?.handleMethodCall(call, result: result)
        }
    }
    
    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        // Log platform call (matching Android behavior)
        MuseLogger.platformCall(call.method, parameters: call.arguments as? [String: Any])
        
        switch call.method {
        case "initializeSDK":
            handleInitializeSDK(result: result)
        case "startDeviceScan":
            handleStartDeviceScan(result: result)
        case "stopDeviceScan":
            handleStopDeviceScan(result: result)
        case "scanDevices":
            handleScanDevices(result: result)
        case "connectDevice":
            handleConnectDevice(call: call, result: result)
        case "disconnectDevice":
            handleDisconnectDevice(call: call, result: result)
        case "startDataStream":
            handleStartDataStream(call: call, result: result)
        case "stopDataStream":
            handleStopDataStream(call: call, result: result)
        case "startEeg":
            handleStartEeg(call: call, result: result)
        case "stopEeg":
            handleStopEeg(call: call, result: result)
        case "startPpg":
            handleStartPpg(call: call, result: result)
        case "stopPpg":
            handleStopPpg(call: call, result: result)
        case "startFnir":
            handleStartFnir(call: call, result: result)
        case "stopFnir":
            handleStopFnir(call: call, result: result)
        case "startEegQuality":
            handleStartEegQuality(call: call, result: result)
        case "stopEegQuality":
            handleStopEegQuality(call: call, result: result)
        case "startPpgQuality":
            handleStartPpgQuality(call: call, result: result)
        case "stopPpgQuality":
            handleStopPpgQuality(call: call, result: result)
        case "startFnirQuality":
            handleStartFnirQuality(call: call, result: result)
        case "stopFnirQuality":
            handleStopFnirQuality(call: call, result: result)
        case "startArtifacts":
            handleStartArtifacts(call: call, result: result)
        case "stopArtifacts":
            handleStopArtifacts(call: call, result: result)
        case "startHsiPrecision":
            handleStartHsiPrecision(call: call, result: result)
        case "stopHsiPrecision":
            handleStopHsiPrecision(call: call, result: result)
        case "startBandPowers":
            handleStartBandPowers(call: call, result: result)
        case "stopBandPowers":
            handleStopBandPowers(call: call, result: result)
        case "startEegDerived":
            handleStartEegDerived(call: call, result: result)
        case "stopEegDerived":
            handleStopEegDerived(call: call, result: result)
        case "startQuantization":
            handleStartQuantization(call: call, result: result)
        case "stopQuantization":
            handleStopQuantization(call: call, result: result)
        case "getSupportedPresets":
            handleGetSupportedPresets(call: call, result: result)
        case "getCurrentPreset":
            handleGetCurrentPreset(call: call, result: result)
        case "setPreset":
            handleSetPreset(call: call, result: result)
        case "getDeviceInfo":
            handleGetDeviceInfo(call: call, result: result)
        case "getAllDeviceInfo":
            handleGetAllDeviceInfo(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    // MARK: - FlutterStreamHandler
    
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }
    
    // MARK: - Event Emission
    
    private func emitEvent(type: String, data: [String: Any]) {
        guard let eventSink = eventSink else { return }
        
        // Log data packet emissions (matching Android behavior)
        if type == "dataPacket" {
            let deviceId = data["deviceId"] as? String ?? "unknown"
            let packetType = data["type"] as? String ?? "unknown"
            let payload = data["payload"] as? [String: Any]
            let payloadKeys = payload?.keys.map { String($0) }
            
            // For EEG packets, show sample values
            var sampleValues: [Double]? = nil
            if packetType == "EEG", let eeg1 = payload?["eeg1"] as? [Double], !eeg1.isEmpty {
                sampleValues = Array(eeg1.prefix(5))
            }
            
            MuseLogger.dataPacket(packetType, deviceId: deviceId, payloadKeys: payloadKeys, sampleValues: sampleValues)
        }
        
        let event: [String: Any] = [
            "type": type,
            "data": data
        ]
        
        eventSink(event)
    }
    
    // MARK: - SDK Initialization
    
    private func handleInitializeSDK(result: @escaping FlutterResult) {
        // iOS typically doesn't require manual permission dialogs for Bluetooth
        // The permissions are handled at the system level
        print("🔧 TEST: MuseLogger should be working now")
        MuseLogger.info("MuseLogger test - this should appear in logs")
        MuseLogger.platformResponse("initializeSDK", result: true)
        result(true)
    }
    
    // MARK: - Device Discovery
    
    private func handleStartDeviceScan(result: @escaping FlutterResult) {
        guard !isScanning else {
            result(true)
            return
        }
        
        isScanning = true
        discoveredMuses.removeAll()
        
        // Set up discovery listener
        museManager.setMuseListener(self)
        
        // Start scanning
        museManager.startListening()
        
        // Emit scan status
        emitEvent(type: "scanStatus", data: [
            "status": Constants.ScanStatus.STARTED,
            "message": "Scanning for Muse devices..."
        ])
        
        MuseLogger.platformResponse("startDeviceScan", result: true)
        result(true)
    }
    
    private func handleStopDeviceScan(result: @escaping FlutterResult) {
        guard isScanning else {
            result(true)
            return
        }
        
        isScanning = false
        museManager.stopListening()
        
        // Emit scan status
        emitEvent(type: "scanStatus", data: [
            "status": Constants.ScanStatus.STOPPED,
            "message": "Scan stopped"
        ])
        
        result(true)
    }
    
    private func handleScanDevices(result: @escaping FlutterResult) {
        let devices = discoveredMuses.values.map { muse in
            createDeviceMap(from: muse)
        }
        
        result(devices)
    }
    
    // MARK: - Device Connection
    
    private func handleConnectDevice(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }
        
        // Find the device in discovered devices
        guard let muse = discoveredMuses[deviceId] else {
            MuseLogger.warn("Device not found: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }
        
        // Critical: Stop listening before connecting (required by iOS SDK)
        if isScanning {
            museManager.stopListening()
            isScanning = false
        }
        
        // Register connection listener for this device
        muse.register(self)
        
        // Use runAsynchronously for easier connection management
        muse.runAsynchronously()
        
        // Store the device as connecting
        connectedMuses[deviceId] = muse
        
        // Emit connection status
        emitEvent(type: "connectionStatus", data: [
            "id": deviceId,
            "connectionState": "CONNECTING",
            "message": "Connecting to device..."
        ])
        
        result(true)
    }
    
    private func handleDisconnectDevice(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            result(false)
            return
        }
        
        // Disconnect the device
        muse.disconnect()
        
        // Remove from connected devices
        connectedMuses.removeValue(forKey: deviceId)
        
        // Emit disconnection status
        emitEvent(type: "connectionStatus", data: [
            "id": deviceId,
            "connectionState": Constants.ConnectionStates.DISCONNECTED,
            "message": "Device disconnected"
        ])
        
        result(true)
    }
    
    // MARK: - Data Streaming (Placeholder for Milestone 3)
    
    private func handleStartDataStream(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for data streaming: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }
        
        // Start data transmission
        muse.enableDataTransmission(true)
        isDataStreaming = true
        
        MuseLogger.info("Started data streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    private func handleStopDataStream(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for stopping data streaming: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }
        
        // Stop data transmission
        muse.enableDataTransmission(false)
        isDataStreaming = false
        
        // Clear active signals
        activeSignals.removeAll()
        
        MuseLogger.info("Stopped data streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    // MARK: - Signal Control (Placeholders for later milestones)
    
    private func handleStartEeg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for starting EEG: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }
        
        // Register data listener for EEG packets
        muse.register(self, type: IXNMuseDataPacketType.eeg)
        activeSignals.insert("eeg")
        
        MuseLogger.info("Started EEG streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    private func handleStopEeg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for stopping EEG: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }
        
        // Unregister data listener for EEG packets
        muse.unregisterDataListener(self, type: IXNMuseDataPacketType.eeg)
        activeSignals.remove("eeg")
        
        MuseLogger.info("Stopped EEG streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    private func handleStartPpg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }

        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for starting PPG: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }

        // Register data listener for PPG packets
        muse.register(self, type: IXNMuseDataPacketType.ppg)
        activeSignals.insert("ppg")

        MuseLogger.info("Started PPG streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    private func handleStopPpg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }

        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for stopping PPG: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }

        // Unregister data listener for PPG packets
        muse.unregisterDataListener(self, type: IXNMuseDataPacketType.ppg)
        activeSignals.remove("ppg")

        MuseLogger.info("Stopped PPG streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    private func handleStartFnir(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }

        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for starting fNIR: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }

        // Register data listener for OPTICS packets
        muse.register(self, type: IXNMuseDataPacketType.optics)
        activeSignals.insert("fnir")

        MuseLogger.info("Started fNIR streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    private func handleStopFnir(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }

        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for stopping fNIR: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }

        // Unregister data listener for OPTICS packets
        muse.unregisterDataListener(self, type: IXNMuseDataPacketType.optics)
        activeSignals.remove("fnir")

        MuseLogger.info("Stopped fNIR streaming for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    // MARK: - Quality Measurements (Placeholders for later milestones)
    
    private func handleStartEegQuality(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStopEegQuality(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStartPpgQuality(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStopPpgQuality(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStartFnirQuality(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStopFnirQuality(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStartArtifacts(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStopArtifacts(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    // MARK: - Advanced Features (Placeholders for later milestones)
    
    private func handleStartHsiPrecision(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    private func handleStopHsiPrecision(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    private func handleStartBandPowers(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    private func handleStopBandPowers(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    private func handleStartEegDerived(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    private func handleStopEegDerived(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    private func handleStartQuantization(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    private func handleStopQuantization(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 8
        result(false)
    }
    
    // MARK: - Preset Management (Placeholders for Milestone 6)
    
    private func handleGetSupportedPresets(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // Note: getSupportedPresets is handled by Dart PresetManager using PresetsConfig
        // This method should not be called by the Flutter app, but we return empty list for safety
        MuseLogger.warn("getSupportedPresets called on native side - this should be handled by Dart", tag: "MuseChannelHandler")
        result([])
    }
    
    private func handleGetCurrentPreset(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(nil)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for getting preset: \(deviceId)", tag: "MuseChannelHandler")
            result(nil)
            return
        }
        
        // Get configuration to access current preset
        guard let config = muse.getConfiguration() else {
            MuseLogger.warn("Configuration not available for device: \(deviceId)", tag: "MuseChannelHandler")
            result(nil)
            return
        }
        
        let currentPreset = config.getPreset()
        let presetString = presetToString(currentPreset)
        
        MuseLogger.info("Current preset for device \(deviceId): \(presetString)", tag: "MuseChannelHandler")
        result(presetString)
    }
    
    private func handleSetPreset(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String,
              let presetString = args["presetName"] as? String else {
            result(false)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for setting preset: \(deviceId)", tag: "MuseChannelHandler")
            result(false)
            return
        }
        
        // Convert string to preset enum
        guard let preset = stringToPreset(presetString) else {
            MuseLogger.error("Invalid preset string: \(presetString)", tag: "MuseChannelHandler")
            result(false)
            return
        }
        
        // Set the preset
        muse.setPreset(preset)
        
        MuseLogger.info("Set preset \(presetString) for device: \(deviceId)", tag: "MuseChannelHandler")
        result(true)
    }
    
    // MARK: - Preset Helper Functions
    
    /// Converts IXNMusePreset enum to string
    private func presetToString(_ preset: IXNMusePreset) -> String {
        switch preset {
        case IXNMusePreset.preset10:
            return "PRESET_10"
        case IXNMusePreset.preset12:
            return "PRESET_12"
        case IXNMusePreset.preset14:
            return "PRESET_14"
        case IXNMusePreset.preset20:
            return "PRESET_20"
        case IXNMusePreset.preset21:
            return "PRESET_21"
        case IXNMusePreset.preset22:
            return "PRESET_22"
        case IXNMusePreset.preset23:
            return "PRESET_23"
        case IXNMusePreset.presetAb:
            return "PRESET_AB"
        case IXNMusePreset.presetAd:
            return "PRESET_AD"
        case IXNMusePreset.preset31:
            return "PRESET_31"
        case IXNMusePreset.preset32:
            return "PRESET_32"
        case IXNMusePreset.preset50:
            return "PRESET_50"
        case IXNMusePreset.preset51:
            return "PRESET_51"
        case IXNMusePreset.preset52:
            return "PRESET_52"
        case IXNMusePreset.preset53:
            return "PRESET_53"
        case IXNMusePreset.preset54:
            return "PRESET_54"
        case IXNMusePreset.preset55:
            return "PRESET_55"
        case IXNMusePreset.preset60:
            return "PRESET_60"
        case IXNMusePreset.preset61:
            return "PRESET_61"
        case IXNMusePreset.preset63:
            return "PRESET_63"
        case IXNMusePreset.preset1021:
            return "PRESET_1021"
        case IXNMusePreset.preset1022:
            return "PRESET_1022"
        case IXNMusePreset.preset1023:
            return "PRESET_1023"
        case IXNMusePreset.preset1024:
            return "PRESET_1024"
        case IXNMusePreset.preset1025:
            return "PRESET_1025"
        case IXNMusePreset.preset1026:
            return "PRESET_1026"
        case IXNMusePreset.preset1027:
            return "PRESET_1027"
        case IXNMusePreset.preset1028:
            return "PRESET_1028"
        case IXNMusePreset.preset1029:
            return "PRESET_1029"
        case IXNMusePreset.preset102A:
            return "PRESET_102A"
        case IXNMusePreset.preset1031:
            return "PRESET_1031"
        case IXNMusePreset.preset1032:
            return "PRESET_1032"
        case IXNMusePreset.preset1033:
            return "PRESET_1033"
        case IXNMusePreset.preset1034:
            return "PRESET_1034"
        case IXNMusePreset.preset1035:
            return "PRESET_1035"
        case IXNMusePreset.preset1036:
            return "PRESET_1036"
        case IXNMusePreset.preset1041:
            return "PRESET_1041"
        case IXNMusePreset.preset1042:
            return "PRESET_1042"
        case IXNMusePreset.preset1043:
            return "PRESET_1043"
        case IXNMusePreset.preset1044:
            return "PRESET_1044"
        case IXNMusePreset.preset1045:
            return "PRESET_1045"
        case IXNMusePreset.preset1046:
            return "PRESET_1046"
        default:
            return "UNKNOWN"
        }
    }
    
    /// Converts IXNMuseModel enum to string
    private func modelToString(_ model: IXNMuseModel) -> String {
        switch model {
        case IXNMuseModel.mu01:
            return "MU-01"
        case IXNMuseModel.mu02:
            return "MU-02"
        case IXNMuseModel.mu03:
            return "MU-03"
        case IXNMuseModel.mu04:
            return "MU-04"
        case IXNMuseModel.mu05:
            return "MU-05"
        case IXNMuseModel.mu06:
            return "MU-06"
        case IXNMuseModel.ms03:
            return "MS-03"
        default:
            return "UNKNOWN"
        }
    }
    
    /// Converts string to IXNMusePreset enum
    private func stringToPreset(_ presetString: String) -> IXNMusePreset? {
        switch presetString {
        case "PRESET_10":
            return IXNMusePreset.preset10
        case "PRESET_12":
            return IXNMusePreset.preset12
        case "PRESET_14":
            return IXNMusePreset.preset14
        case "PRESET_20":
            return IXNMusePreset.preset20
        case "PRESET_21":
            return IXNMusePreset.preset21
        case "PRESET_22":
            return IXNMusePreset.preset22
        case "PRESET_23":
            return IXNMusePreset.preset23
        case "PRESET_AB":
            return IXNMusePreset.presetAb
        case "PRESET_AD":
            return IXNMusePreset.presetAd
        case "PRESET_31":
            return IXNMusePreset.preset31
        case "PRESET_32":
            return IXNMusePreset.preset32
        case "PRESET_50":
            return IXNMusePreset.preset50
        case "PRESET_51":
            return IXNMusePreset.preset51
        case "PRESET_52":
            return IXNMusePreset.preset52
        case "PRESET_53":
            return IXNMusePreset.preset53
        case "PRESET_54":
            return IXNMusePreset.preset54
        case "PRESET_55":
            return IXNMusePreset.preset55
        case "PRESET_60":
            return IXNMusePreset.preset60
        case "PRESET_61":
            return IXNMusePreset.preset61
        case "PRESET_63":
            return IXNMusePreset.preset63
        case "PRESET_1021":
            return IXNMusePreset.preset1021
        case "PRESET_1022":
            return IXNMusePreset.preset1022
        case "PRESET_1023":
            return IXNMusePreset.preset1023
        case "PRESET_1024":
            return IXNMusePreset.preset1024
        case "PRESET_1025":
            return IXNMusePreset.preset1025
        case "PRESET_1026":
            return IXNMusePreset.preset1026
        case "PRESET_1027":
            return IXNMusePreset.preset1027
        case "PRESET_1028":
            return IXNMusePreset.preset1028
        case "PRESET_1029":
            return IXNMusePreset.preset1029
        case "PRESET_102A":
            return IXNMusePreset.preset102A
        case "PRESET_1031":
            return IXNMusePreset.preset1031
        case "PRESET_1032":
            return IXNMusePreset.preset1032
        case "PRESET_1033":
            return IXNMusePreset.preset1033
        case "PRESET_1034":
            return IXNMusePreset.preset1034
        case "PRESET_1035":
            return IXNMusePreset.preset1035
        case "PRESET_1036":
            return IXNMusePreset.preset1036
        case "PRESET_1041":
            return IXNMusePreset.preset1041
        case "PRESET_1042":
            return IXNMusePreset.preset1042
        case "PRESET_1043":
            return IXNMusePreset.preset1043
        case "PRESET_1044":
            return IXNMusePreset.preset1044
        case "PRESET_1045":
            return IXNMusePreset.preset1045
        case "PRESET_1046":
            return IXNMusePreset.preset1046
        default:
            return nil
        }
    }
    
    // MARK: - Device Info Handlers
    
    private func handleGetDeviceInfo(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(nil)
            return
        }
        
        // Find the connected device
        guard let muse = connectedMuses[deviceId] else {
            MuseLogger.warn("Device not found for getting device info: \(deviceId)", tag: "MuseChannelHandler")
            result(nil)
            return
        }
        
        // Create device info map
        let deviceInfo = createDeviceInfoMap(from: muse)
        
        MuseLogger.info("Got device info for device: \(deviceId)", tag: "MuseChannelHandler")
        result(deviceInfo)
    }
    
    private func handleGetAllDeviceInfo(result: @escaping FlutterResult) {
        // Get all connected devices
        let allDevices = connectedMuses.values.map { muse in
            createDeviceInfoMap(from: muse)
        }
        
        MuseLogger.info("Got all device info: \(allDevices.count) devices", tag: "MuseChannelHandler")
        result(allDevices)
    }
    
    /// Creates device info map from Muse object
    private func createDeviceInfoMap(from muse: IXNMuse) -> [String: Any] {
        var deviceInfo: [String: Any] = [:]
        
        // Basic device info
        deviceInfo["id"] = convertUuidToMacAddress(muse.getMacAddress() ?? "unknown")
        deviceInfo["name"] = muse.getName() ?? Constants.Defaults.UNKNOWN
        deviceInfo["address"] = convertUuidToMacAddress(muse.getMacAddress() ?? "unknown")
        deviceInfo["isConnected"] = true
        deviceInfo["connectionState"] = "CONNECTED"
        deviceInfo["rssi"] = muse.getRssi()
        deviceInfo["model"] = modelToString(muse.getModel())
        
        // Version info
        if let version = muse.getVersion() {
            deviceInfo["firmwareVersion"] = version.getFirmwareVersion()
            deviceInfo["hardwareVersion"] = version.getHardwareVersion()
        } else {
            deviceInfo["firmwareVersion"] = Constants.Defaults.UNKNOWN
        }
        deviceInfo["lastSeen"] = Int64(Date().timeIntervalSince1970 * 1000) // milliseconds
        deviceInfo["isPaired"] = true
        
        // Additional device-specific info
        if let configuration = muse.getConfiguration() {
            deviceInfo["preset"] = presetToString(configuration.getPreset())
            deviceInfo["eegChannelCount"] = configuration.getEegChannelCount()
            deviceInfo["batteryDataEnabled"] = configuration.getBatteryDataEnabled()
            deviceInfo["batteryPercentRemaining"] = configuration.getBatteryPercentRemaining()
            deviceInfo["batteryLevel"] = Int(configuration.getBatteryPercentRemaining())
        }
        
        return deviceInfo
    }
    
    // MARK: - Helper Methods
    
    private func createDeviceMap(from muse: IXNMuse) -> [String: Any] {
        return createDeviceMap(from: muse, isConnected: false)
    }
    
    private func createDeviceMap(from muse: IXNMuse, isConnected: Bool) -> [String: Any] {
        // iOS Muse SDK returns UUID format, but Flutter expects MAC address format
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        let deviceId = convertUuidToMacAddress(rawDeviceId)
        
        // Get model - use "Unknown" as fallback like Android if not available during discovery
        let model: String
        if isConnected {
            // After connection, we can get the correct model
            model = convertMuseModelToString(muse.getModel())
        } else {
            // During discovery, try to get model but fallback to "Unknown" like Android
            do {
                model = convertMuseModelToString(muse.getModel())
            } catch {
                model = "Unknown"
            }
        }
        
        return [
            "id": deviceId,
            "name": muse.getName() ?? "Muse Device",
            "address": deviceId, // Use same as ID for parity
            "isConnected": isConnected,
            "connectionState": isConnected ? "CONNECTED" : Constants.ConnectionStates.DISCONNECTED,
            "rssi": muse.getRssi(),
            "model": model,
            "firmwareVersion": "unknown", // Not available in iOS SDK
            "batteryLevel": 0, // Will be updated when connected
            "lastSeen": Int(Date().timeIntervalSince1970 * 1000),
            "isPaired": false
        ]
    }
    
    /// Converts UUID format device ID to MAC address format for Flutter compatibility
    private func convertUuidToMacAddress(_ uuid: String) -> String {
        // If it's already in MAC format, return as-is
        if uuid.contains(":") && uuid.count == 17 {
            return uuid
        }
        
        // If it's a UUID format, convert to MAC address format
        // Remove hyphens and take first 12 characters
        let cleanUuid = uuid.replacingOccurrences(of: "-", with: "")
        let macPrefix = String(cleanUuid.prefix(12))
        
        // Format as MAC address (XX:XX:XX:XX:XX:XX)
        var macAddress = ""
        for (index, char) in macPrefix.enumerated() {
            if index > 0 && index % 2 == 0 {
                macAddress += ":"
            }
            macAddress += String(char)
        }
        
        return macAddress
    }
    
    /// Converts IXNMuseModel enum to string format expected by Flutter
    private func convertMuseModelToString(_ model: IXNMuseModel) -> String {
        switch model.rawValue {
        case 0: // IXNMuseModelMu01
            return "MU_01"
        case 1: // IXNMuseModelMu02
            return "MU_02"
        case 2: // IXNMuseModelMu03
            return "MU_03"
        case 3: // IXNMuseModelMu04
            return "MU_04"
        case 4: // IXNMuseModelMu05
            return "MU_05"
        case 5: // IXNMuseModelMu06
            return "MU_06"
        case 6: // IXNMuseModelMs03
            return "MS_03"
        default:
            return "UNKNOWN"
        }
    }
}

// MARK: - IXNMuseListener

extension MuseChannelHandler: IXNMuseListener {
    
    func museListChanged() {
        // Get updated list of discovered devices
        let muses = museManager.getMuses()
        
        // Update our discovered devices
        discoveredMuses.removeAll()
        for muse in muses {
            let rawDeviceId = muse.getMacAddress() ?? "unknown"
            let deviceId = convertUuidToMacAddress(rawDeviceId)
            discoveredMuses[deviceId] = muse
        }
        
        // Emit device discovery event
        let devices = discoveredMuses.values.map { muse in
            createDeviceMap(from: muse)
        }
        
        emitEvent(type: "deviceDiscovery", data: [
            "devices": devices,
            "scanActive": isScanning
        ])
    }
}

// MARK: - IXNMuseDataListener

extension MuseChannelHandler: IXNMuseDataListener {
    
    func receive(_ packet: IXNMuseDataPacket?, muse: IXNMuse?) {
        guard let packet = packet else { return }
        // Get device ID from the muse object
        let deviceId = getDeviceId(for: muse)
        
        // Map packet type to our event type
        let packetType = packet.packetType()
        let eventType = mapPacketTypeToEventType(packetType)
        
        // Log packet reception (matching Android behavior)
        MuseLogger.packetReceived(eventType, deviceId: deviceId)
        
        // Create payload based on packet type
        var payload: [String: Any] = [:]
        
        switch packetType {
        case IXNMuseDataPacketType.eeg:
            payload = createEegPayload(from: packet)
        case IXNMuseDataPacketType.ppg:
            payload = createPpgPayload(from: packet)
        case IXNMuseDataPacketType.optics:
            payload = createOpticsPayload(from: packet)
        case IXNMuseDataPacketType.battery:
            payload = createBatteryPayload(from: packet)
        case IXNMuseDataPacketType.artifacts:
            // Artifacts are handled by receiveMuseArtifactPacket method
            return
        default:
            // For now, just log unsupported packet types
            MuseLogger.warn("Unsupported packet type: \(packetType)", tag: "MuseChannelHandler")
            return
        }
        
        // Emit data packet event
        emitEvent(type: "dataPacket", data: [
            "deviceId": deviceId,
            "type": eventType,
            "payload": payload,
            "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000) // milliseconds
        ])
    }
    
    /// Maps Muse SDK packet types to our event types
    private func mapPacketTypeToEventType(_ packetType: IXNMuseDataPacketType) -> String {
        switch packetType {
        case IXNMuseDataPacketType.eeg:
            return "EEG"
        case IXNMuseDataPacketType.ppg:
            return "PPG"
        case IXNMuseDataPacketType.optics:
            return "OPTICS"
        case IXNMuseDataPacketType.battery:
            return "BATTERY"
        case IXNMuseDataPacketType.artifacts:
            return "ARTIFACTS"
        default:
            return "UNKNOWN"
        }
    }
    
    /// Creates EEG payload from Muse data packet
    private func createEegPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get EEG values (4 channels: EEG1, EEG2, EEG3, EEG4)
        if let values = packet.values() as? [NSNumber] {
            payload["channels"] = [
                "EEG1": values.count > 0 ? values[0].doubleValue : 0.0,
                "EEG2": values.count > 1 ? values[1].doubleValue : 0.0,
                "EEG3": values.count > 2 ? values[2].doubleValue : 0.0,
                "EEG4": values.count > 3 ? values[3].doubleValue : 0.0
            ]
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    /// Creates PPG payload from Muse data packet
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
    
    /// Creates OPTICS payload from Muse data packet
    private func createOpticsPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get OPTICS values (16 channels, units are microamps)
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
    
    /// Creates battery payload from Muse data packet
    private func createBatteryPayload(from packet: IXNMuseDataPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        if let values = packet.values() as? [NSNumber], values.count > 0 {
            payload["battery_level"] = values[0].doubleValue
        }
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp()
        
        return payload
    }
    
    
    func receive(_ packet: IXNMuseArtifactPacket, muse: IXNMuse?) {
        // Get device ID from the muse object
        let deviceId = getDeviceId(for: muse)
        
        // Log artifact packet reception (matching Android behavior)
        MuseLogger.artifactPacketReceived(deviceId)
        
        // Create artifacts payload
        let payload = createArtifactsPayload(from: packet)
        
        // Emit data packet event
        emitEvent(type: "dataPacket", data: [
            "deviceId": deviceId,
            "type": "ARTIFACTS",
            "payload": payload,
            "app_timestamp": Int64(Date().timeIntervalSince1970 * 1000) // milliseconds
        ])
    }
    
    /// Creates artifacts payload from Muse artifact packet
    private func createArtifactsPayload(from packet: IXNMuseArtifactPacket) -> [String: Any] {
        var payload: [String: Any] = [:]
        
        // Get artifact values directly from properties
        payload["headbandOn"] = packet.headbandOn
        payload["blink"] = packet.blink
        payload["jawClench"] = packet.jawClench
        
        // Add timestamp
        payload["timestamp"] = packet.timestamp
        
        return payload
    }
}

// MARK: - IXNMuseConnectionListener

extension MuseChannelHandler: IXNMuseConnectionListener {
    
    func receive(_ packet: IXNMuseConnectionPacket, muse: IXNMuse?) {
        // Get device ID from the muse object
        let deviceId = getDeviceId(for: muse)
        
        switch packet.currentConnectionState {
        case .connected:
            MuseLogger.info("Device connected: \(deviceId)", tag: "MuseChannelHandler")
            
            // Re-emit device info with correct model after connection (like Android)
            if let connectedMuse = muse {
                let updatedDevice = createDeviceMap(from: connectedMuse, isConnected: true)
                emitEvent(type: "deviceDiscovery", data: [
                    "devices": [updatedDevice],
                    "scanActive": isScanning
                ])
                MuseLogger.info("Re-emitted device info with correct model after connection", tag: "MuseChannelHandler")
            }
            
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "CONNECTED",
                "message": "Device connected successfully"
            ])
            
        case .connecting:
            MuseLogger.info("Device connecting: \(deviceId)", tag: "MuseChannelHandler")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "CONNECTING",
                "message": "Connecting to device..."
            ])
            
        case .disconnected:
            MuseLogger.info("Device disconnected: \(deviceId)", tag: "MuseChannelHandler")
            // Remove from connected devices
            connectedMuses.removeValue(forKey: deviceId)
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": Constants.ConnectionStates.DISCONNECTED,
                "message": "Device disconnected"
            ])
            
        case .needsUpdate:
            MuseLogger.warn("Device needs update: \(deviceId)", tag: "MuseChannelHandler")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "NEEDS_UPDATE",
                "message": "Device firmware needs update"
            ])
            
        case .unknown:
            MuseLogger.warn("Device unknown state: \(deviceId)", tag: "MuseChannelHandler")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "UNKNOWN",
                "message": "Device in unknown state"
            ])
            
        @unknown default:
            MuseLogger.warn("Device unknown connection state: \(deviceId)", tag: "MuseChannelHandler")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "UNKNOWN",
                "message": "Device in unknown state"
            ])
        }
    }
    
    /// Helper method to get device ID from muse object
    private func getDeviceId(for muse: IXNMuse?) -> String {
        guard let muse = muse else { return "unknown" }
        
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        return convertUuidToMacAddress(rawDeviceId)
    }
}
