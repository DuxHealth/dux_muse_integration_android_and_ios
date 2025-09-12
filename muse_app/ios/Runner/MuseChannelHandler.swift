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
    
    // MARK: - Device Connection
    
    private func handleConnectDevice(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let deviceId = args["deviceId"] as? String else {
            result(false)
            return
        }
        
        // Find the device in discovered devices
        guard let muse = discoveredMuses[deviceId] else {
            print("Device not found: \(deviceId)")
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
            "deviceId": deviceId,
            "status": "DISCONNECTED",
            "message": "Device disconnected"
        ])
        
        result(true)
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
        // iOS Muse SDK returns UUID format, but Flutter expects MAC address format
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        let deviceId = convertUuidToMacAddress(rawDeviceId)
        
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

// MARK: - IXNMuseConnectionListener

extension MuseChannelHandler: IXNMuseConnectionListener {
    
    func receive(_ packet: IXNMuseConnectionPacket, muse: IXNMuse?) {
        // Get device ID from the muse object
        let deviceId = getDeviceId(for: muse)
        
        switch packet.currentConnectionState {
        case .connected:
            print("Device connected: \(deviceId)")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "CONNECTED",
                "message": "Device connected successfully"
            ])
            
        case .connecting:
            print("Device connecting: \(deviceId)")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "CONNECTING",
                "message": "Connecting to device..."
            ])
            
        case .disconnected:
            print("Device disconnected: \(deviceId)")
            // Remove from connected devices
            connectedMuses.removeValue(forKey: deviceId)
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "DISCONNECTED",
                "message": "Device disconnected"
            ])
            
        case .needsUpdate:
            print("Device needs update: \(deviceId)")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "NEEDS_UPDATE",
                "message": "Device firmware needs update"
            ])
            
        case .unknown:
            print("Device unknown state: \(deviceId)")
            emitEvent(type: "connectionStatus", data: [
                "id": deviceId,
                "connectionState": "UNKNOWN",
                "message": "Device in unknown state"
            ])
            
        @unknown default:
            print("Device unknown connection state: \(deviceId)")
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
