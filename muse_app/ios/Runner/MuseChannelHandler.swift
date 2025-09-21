import Flutter
import Foundation
import UIKit

/// Handles Flutter platform channel communication for Muse SDK operations on iOS.
/// 
/// This class implements the bridge between Flutter and the native iOS Muse SDK,
/// providing the same interface as the Android implementation. It delegates to
/// FlutterBridge for all actual implementation.
class MuseChannelHandler: NSObject, FlutterStreamHandler {
    
    // MARK: - Properties
    
    private let flutterBridge: FlutterBridge
    private let museService: MuseService
    private let permissionManager: PermissionManager
    
    // MARK: - Initialization
    
    init(messenger: FlutterBinaryMessenger, appDelegate: AppDelegate? = nil) {
        // Initialize dependencies
        self.permissionManager = PermissionManager()
        let deviceRegistry = DeviceRegistry()
        let deviceInfoMapper = DeviceInfoMapper()
        
        // Initialize MuseService first
        self.museService = MuseService(emitter: nil) // Will be set after FlutterBridge creation
        
        self.flutterBridge = FlutterBridge(
            messenger: messenger,
            permissions: permissionManager,
            callbacks: museService,
            appDelegate: appDelegate
        )
        
        super.init()
        
        // Set FlutterBridge as emitter for MuseService
        museService.setEmitter(flutterBridge)
    }
    
    // MARK: - Public Methods
    
    /// Validates that all required permissions are granted.
    /// Equivalent to Android MainActivity permission validation.
    /// 
    /// - Returns: true if all permissions are granted, false otherwise
    func validatePermissions() -> Bool {
        print("MuseChannelHandler: validatePermissions called")
        let result = permissionManager.hasRequiredPermissions()
        print("MuseChannelHandler: Permission validation result: \(result)")
        return result
    }
    
    /// Initializes the Muse service.
    /// Equivalent to Android MainActivity delegating to MuseService.initialize().
    /// 
    /// - Returns: true if initialization successful, false otherwise
    func initializeMuseService() -> Bool {
        print("MuseChannelHandler: initializeMuseService called")
        let result = museService.initialize()
        print("MuseChannelHandler: MuseService.initialize() returned: \(result)")
        return result
    }
    
    /// Checks if the Muse service is initialized.
    /// 
    /// - Returns: true if initialized, false otherwise
    func isInitialized() -> Bool {
        return museService.getInitializationState()
    }
    
    /// Starts device scanning.
    /// Equivalent to Android MainActivity delegating to MuseService.startScan().
    /// 
    /// - Returns: true if scanning started successfully, false otherwise
    func startDeviceScan() -> Bool {
        print("MuseChannelHandler: startDeviceScan called")
        let result = museService.startScan()
        print("MuseChannelHandler: MuseService.startScan() returned: \(result)")
        return result
    }
    
    /// Stops device scanning.
    /// Equivalent to Android MainActivity delegating to MuseService.stopScan().
    /// 
    /// - Returns: true if scanning stopped successfully, false otherwise
    func stopDeviceScan() -> Bool {
        print("MuseChannelHandler: stopDeviceScan called")
        let result = museService.stopScan()
        print("MuseChannelHandler: MuseService.stopScan() returned: \(result)")
        return result
    }
    
    /// Connects to a specific device.
    /// Equivalent to Android MainActivity delegating to MuseService.connect().
    /// 
    /// - Parameter deviceId: The device ID to connect to
    /// - Returns: true if connection started successfully, false otherwise
    func connectDevice(deviceId: String) -> Bool {
        print("MuseChannelHandler: connectDevice called with deviceId: \(deviceId)")
        let result = museService.connect(deviceId: deviceId)
        print("MuseChannelHandler: MuseService.connect() returned: \(result)")
        return result
    }
    
    /// Disconnects from a specific device or all devices.
    /// Equivalent to Android MainActivity delegating to MuseService.disconnect().
    /// 
    /// - Parameter deviceId: The device ID to disconnect from, or nil for all devices
    /// - Returns: true if disconnection started successfully, false otherwise
    func disconnectDevice(deviceId: String?) -> Bool {
        print("MuseChannelHandler: disconnectDevice called with deviceId: \(deviceId ?? "nil")")
        let result = museService.disconnect(deviceId: deviceId)
        print("MuseChannelHandler: MuseService.disconnect() returned: \(result)")
        return result
    }
    
    // MARK: - FlutterStreamHandler Implementation
    
    /// Gets device information for a specific device.
    /// Delegates to MuseService for actual implementation.
    /// 
    /// - Parameter deviceId: The device ID to get info for, or nil for first available device
    /// - Returns: Device information map or nil if device not found
    func getDeviceInfo(deviceId: String?) -> [String: Any]? {
        print("MuseChannelHandler: getDeviceInfo called with deviceId: \(deviceId ?? "nil")")
        return museService.getDeviceInfo(deviceId: deviceId)
    }
    
    /// Gets device information for all available devices.
    /// Delegates to MuseService for actual implementation.
    /// 
    /// - Returns: List of device information maps
    func getAllDeviceInfo() -> [[String: Any]] {
        print("MuseChannelHandler: getAllDeviceInfo called")
        return museService.getAllDeviceInfo()
    }
    
    /// Gets current preset for a specific device.
    /// Delegates to MuseService for actual implementation.
    /// 
    /// - Parameter deviceId: The device ID to get preset for, or nil for first available device
    /// - Returns: Current preset name or nil if device not found
    func getCurrentPreset(deviceId: String?) -> String? {
        print("MuseChannelHandler: getCurrentPreset called with deviceId: \(deviceId ?? "nil")")
        return museService.getCurrentPreset(deviceId: deviceId)
    }
    
    /// Sets preset for a specific device.
    /// Delegates to MuseService for actual implementation.
    /// 
    /// - Parameters:
    ///   - deviceId: The device ID to set preset for
    ///   - presetName: The name of the preset to apply
    /// - Returns: true if preset was set successfully, false otherwise
    func setPreset(deviceId: String?, presetName: String?) -> Bool {
        print("MuseChannelHandler: setPreset called with deviceId: \(deviceId ?? "nil"), presetName: \(presetName ?? "nil")")
        return museService.setPreset(deviceId: deviceId, presetName: presetName)
    }
    
    // MARK: - Packet Flow Methods (matching Kotlin flows)
    
    /// Starts EEG streaming for a specific device.
    /// Equivalent to Android MuseService.startEeg().
    func startEeg(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startEeg called with deviceId: \(deviceId ?? "nil")")
        return museService.startEeg(deviceId: deviceId)
    }
    
    /// Stops EEG streaming for a specific device.
    /// Equivalent to Android MuseService.stopEeg().
    func stopEeg(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopEeg called with deviceId: \(deviceId ?? "nil")")
        return museService.stopEeg(deviceId: deviceId)
    }
    
    /// Starts PPG streaming for a specific device.
    /// Equivalent to Android MuseService.startPpg().
    func startPpg(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startPpg called with deviceId: \(deviceId ?? "nil")")
        return museService.startPpg(deviceId: deviceId)
    }
    
    /// Stops PPG streaming for a specific device.
    /// Equivalent to Android MuseService.stopPpg().
    func stopPpg(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopPpg called with deviceId: \(deviceId ?? "nil")")
        return museService.stopPpg(deviceId: deviceId)
    }
    
    /// Starts fNIRS (OPTICS) streaming for a specific device.
    /// Equivalent to Android MuseService.startFnir().
    func startFnir(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startFnir called with deviceId: \(deviceId ?? "nil")")
        return museService.startFnir(deviceId: deviceId)
    }
    
    /// Stops fNIRS (OPTICS) streaming for a specific device.
    /// Equivalent to Android MuseService.stopFnir().
    func stopFnir(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopFnir called with deviceId: \(deviceId ?? "nil")")
        return museService.stopFnir(deviceId: deviceId)
    }
    
    /// Starts EEG quality measurement for a specific device.
    /// Equivalent to Android MuseService.startEegQuality().
    func startEegQuality(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startEegQuality called with deviceId: \(deviceId ?? "nil")")
        return museService.startEegQuality(deviceId: deviceId)
    }
    
    /// Stops EEG quality measurement for a specific device.
    /// Equivalent to Android MuseService.stopEegQuality().
    func stopEegQuality(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopEegQuality called with deviceId: \(deviceId ?? "nil")")
        return museService.stopEegQuality(deviceId: deviceId)
    }
    
    /// Starts PPG quality measurement for a specific device.
    /// Equivalent to Android MuseService.startPpgQuality().
    func startPpgQuality(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startPpgQuality called with deviceId: \(deviceId ?? "nil")")
        return museService.startPpgQuality(deviceId: deviceId)
    }
    
    /// Stops PPG quality measurement for a specific device.
    /// Equivalent to Android MuseService.stopPpgQuality().
    func stopPpgQuality(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopPpgQuality called with deviceId: \(deviceId ?? "nil")")
        return museService.stopPpgQuality(deviceId: deviceId)
    }
    
    /// Starts artifacts monitoring for a specific device.
    /// Equivalent to Android MuseService.startArtifacts().
    func startArtifacts(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startArtifacts called with deviceId: \(deviceId ?? "nil")")
        return museService.startArtifacts(deviceId: deviceId)
    }
    
    /// Stops artifacts monitoring for a specific device.
    /// Equivalent to Android MuseService.stopArtifacts().
    func stopArtifacts(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopArtifacts called with deviceId: \(deviceId ?? "nil")")
        return museService.stopArtifacts(deviceId: deviceId)
    }
    
    /// Starts HSI precision monitoring for a specific device.
    /// Equivalent to Android MuseService.startHsiPrecision().
    func startHsiPrecision(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startHsiPrecision called with deviceId: \(deviceId ?? "nil")")
        return museService.startHsiPrecision(deviceId: deviceId)
    }
    
    /// Stops HSI precision monitoring for a specific device.
    /// Equivalent to Android MuseService.stopHsiPrecision().
    func stopHsiPrecision(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopHsiPrecision called with deviceId: \(deviceId ?? "nil")")
        return museService.stopHsiPrecision(deviceId: deviceId)
    }
    
    /// Starts band powers monitoring for a specific device.
    /// Equivalent to Android MuseService.startBandPowers().
    func startBandPowers(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startBandPowers called with deviceId: \(deviceId ?? "nil")")
        return museService.startBandPowers(deviceId: deviceId)
    }
    
    /// Stops band powers monitoring for a specific device.
    /// Equivalent to Android MuseService.stopBandPowers().
    func stopBandPowers(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopBandPowers called with deviceId: \(deviceId ?? "nil")")
        return museService.stopBandPowers(deviceId: deviceId)
    }
    
    /// Starts EEG derived monitoring for a specific device.
    /// Equivalent to Android MuseService.startEegDerived().
    func startEegDerived(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startEegDerived called with deviceId: \(deviceId ?? "nil")")
        return museService.startEegDerived(deviceId: deviceId)
    }
    
    /// Stops EEG derived monitoring for a specific device.
    /// Equivalent to Android MuseService.stopEegDerived().
    func stopEegDerived(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopEegDerived called with deviceId: \(deviceId ?? "nil")")
        return museService.stopEegDerived(deviceId: deviceId)
    }
    
    /// Starts quantization monitoring for a specific device.
    /// Equivalent to Android MuseService.startQuantization().
    func startQuantization(deviceId: String?) -> Bool {
        print("MuseChannelHandler: startQuantization called with deviceId: \(deviceId ?? "nil")")
        return museService.startQuantization(deviceId: deviceId)
    }
    
    /// Stops quantization monitoring for a specific device.
    /// Equivalent to Android MuseService.stopQuantization().
    func stopQuantization(deviceId: String?) -> Bool {
        print("MuseChannelHandler: stopQuantization called with deviceId: \(deviceId ?? "nil")")
        return museService.stopQuantization(deviceId: deviceId)
    }
    
    func startDataStream(deviceId: String, result: @escaping FlutterResult) {
        print("MuseChannelHandler: startDataStream called with deviceId: \(deviceId)")
        museService.startDataStream(deviceId: deviceId, result: result)
    }
    
    func stopDataStream(deviceId: String, result: @escaping FlutterResult) {
        print("MuseChannelHandler: stopDataStream called with deviceId: \(deviceId)")
        museService.stopDataStream(deviceId: deviceId, result: result)
    }
    
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        return flutterBridge.onListen(withArguments: arguments, eventSink: events)
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        return flutterBridge.onCancel(withArguments: arguments)
    }
}
