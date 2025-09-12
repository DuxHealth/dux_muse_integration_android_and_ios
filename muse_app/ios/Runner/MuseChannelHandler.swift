import Flutter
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
            "status": "started",
            "message": "Scanning for Muse devices..."
        ])
        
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
            "status": "stopped",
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
    
    // MARK: - Device Connection (Placeholder for Milestone 2)
    
    private func handleConnectDevice(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 2
        result(false)
    }
    
    private func handleDisconnectDevice(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 2
        result(false)
    }
    
    // MARK: - Data Streaming (Placeholder for Milestone 3)
    
    private func handleStartDataStream(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 3
        result(false)
    }
    
    private func handleStopDataStream(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 3
        result(false)
    }
    
    // MARK: - Signal Control (Placeholders for later milestones)
    
    private func handleStartEeg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 3
        result(false)
    }
    
    private func handleStopEeg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 3
        result(false)
    }
    
    private func handleStartPpg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStopPpg(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 4
        result(false)
    }
    
    private func handleStartFnir(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 5
        result(false)
    }
    
    private func handleStopFnir(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 5
        result(false)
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
        // TODO: Implement in Milestone 6
        result([])
    }
    
    private func handleGetCurrentPreset(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 6
        result(nil)
    }
    
    private func handleSetPreset(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 6
        result(false)
    }
    
    // MARK: - Device Info (Placeholders for Milestone 7)
    
    private func handleGetDeviceInfo(call: FlutterMethodCall, result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 7
        result(nil)
    }
    
    private func handleGetAllDeviceInfo(result: @escaping FlutterResult) {
        // TODO: Implement in Milestone 7
        result([])
    }
    
    // MARK: - Helper Methods
    
    private func createDeviceMap(from muse: IXNMuse) -> [String: Any] {
        // Use a stable identifier - iOS doesn't expose MAC addresses
        let deviceId = muse.getMacAddress() ?? "unknown"
        
        return [
            "id": deviceId,
            "name": muse.getName() ?? "Muse Device",
            "address": deviceId, // Use same as ID for parity
            "isConnected": false,
            "connectionState": "DISCONNECTED",
            "rssi": muse.getRssi(),
            "model": muse.getModel().rawValue,
            "firmwareVersion": "unknown", // Not available in iOS SDK
            "batteryLevel": 0, // Will be updated when connected
            "lastSeen": Int(Date().timeIntervalSince1970 * 1000),
            "isPaired": false
        ]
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
            let deviceId = muse.getMacAddress() ?? "unknown"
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
