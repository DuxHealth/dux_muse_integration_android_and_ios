import Flutter
import Foundation

/// Bridge class for Flutter-native communication in the Muse iOS app.
/// Handles method channel calls from Flutter and event channel emissions to Flutter.
/// Manages the communication layer between Flutter UI and native Muse SDK operations.
/// 
/// - Parameters:
///   - messenger: The binary messenger for Flutter communication
///   - permissions: The permission manager for handling runtime permissions
///   - callbacks: The callbacks interface for handling method channel calls
class FlutterBridge {
    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private let permissions: PermissionManager
    private let callbacks: Callbacks
    private var eventSink: FlutterEventSink?
    
    init(messenger: FlutterBinaryMessenger, permissions: PermissionManager, callbacks: Callbacks) {
        self.methodChannel = FlutterMethodChannel(name: "muse_methods", binaryMessenger: messenger)
        self.eventChannel = FlutterEventChannel(name: "muse_events", binaryMessenger: messenger)
        self.permissions = permissions
        self.callbacks = callbacks
        
        setupMethodChannel()
        eventChannel.setStreamHandler(self)
    }
    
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
            callbacks.initializeSdk(result: result)
        case "startDeviceScan":
            callbacks.startDeviceScan(result: result)
        case "stopDeviceScan":
            callbacks.stopDeviceScan(result: result)
        case "scanDevices":
            callbacks.scanDevices(result: result)
        case "connectDevice":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.connectDevice(deviceId: deviceId, result: result)
        case "disconnectDevice":
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            callbacks.disconnectDevice(deviceId: deviceId, result: result)
        case "startDataStream":
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            callbacks.startDataStream(deviceId: deviceId, result: result)
        case "stopDataStream":
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            callbacks.stopDataStream(deviceId: deviceId, result: result)
        case "startEeg":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startEeg(deviceId: deviceId, result: result)
        case "stopEeg":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopEeg(deviceId: deviceId, result: result)
        case "startPpg":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startPpg(deviceId: deviceId, result: result)
        case "stopPpg":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopPpg(deviceId: deviceId, result: result)
        case "startFnir":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startFnir(deviceId: deviceId, result: result)
        case "stopFnir":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopFnir(deviceId: deviceId, result: result)
        case "startEegQuality":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startEegQuality(deviceId: deviceId, result: result)
        case "stopEegQuality":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopEegQuality(deviceId: deviceId, result: result)
        case "startPpgQuality":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startPpgQuality(deviceId: deviceId, result: result)
        case "stopPpgQuality":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopPpgQuality(deviceId: deviceId, result: result)
        case "startFnirQuality":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startFnirQuality(deviceId: deviceId, result: result)
        case "stopFnirQuality":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopFnirQuality(deviceId: deviceId, result: result)
        case "startArtifacts":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startArtifacts(deviceId: deviceId, result: result)
        case "stopArtifacts":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopArtifacts(deviceId: deviceId, result: result)
        case "startHsiPrecision":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startHsiPrecision(deviceId: deviceId, result: result)
        case "stopHsiPrecision":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopHsiPrecision(deviceId: deviceId, result: result)
        case "startBandPowers":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startBandPowers(deviceId: deviceId, result: result)
        case "stopBandPowers":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopBandPowers(deviceId: deviceId, result: result)
        case "startEegDerived":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startEegDerived(deviceId: deviceId, result: result)
        case "stopEegDerived":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopEegDerived(deviceId: deviceId, result: result)
        case "startQuantization":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startQuantization(deviceId: deviceId, result: result)
        case "stopQuantization":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopQuantization(deviceId: deviceId, result: result)
        case "getSupportedPresets":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result([])
                return
            }
            callbacks.getSupportedPresets(deviceId: deviceId, result: result)
        case "getCurrentPreset":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(nil)
                return
            }
            callbacks.getCurrentPreset(deviceId: deviceId, result: result)
        case "setPreset":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String,
                  let presetName = args["presetName"] as? String else {
                result(false)
                return
            }
            callbacks.setPreset(deviceId: deviceId, presetName: presetName, result: result)
        case "getDeviceInfo":
            guard let args = call.arguments as? [String: Any] else {
                result([:])
                return
            }
            let deviceId = args["deviceId"] as? String
            callbacks.getDeviceInfo(deviceId: deviceId, result: result)
        case "getAllDeviceInfo":
            callbacks.getAllDeviceInfo(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    /// Emits an event to Flutter
    func emitEvent(type: String, data: [String: Any]) {
        guard let eventSink = eventSink else {
            MuseLogger.warn("Event sink not available, cannot emit event: \(type)", tag: "FlutterBridge")
            return
        }
        
        let event = AppEvent(type: type, data: data)
        let payload = EventPayloadMapper.mapToFlutterPayload(event)
        eventSink(payload)
    }
}

// MARK: - FlutterStreamHandler
extension FlutterBridge: FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }
}

// MARK: - Callbacks Protocol
protocol Callbacks {
    func initializeSdk(result: @escaping FlutterResult)
    func startDeviceScan(result: @escaping FlutterResult)
    func stopDeviceScan(result: @escaping FlutterResult)
    func scanDevices(result: @escaping FlutterResult)
    func connectDevice(deviceId: String, result: @escaping FlutterResult)
    func disconnectDevice(deviceId: String?, result: @escaping FlutterResult)
    func startDataStream(deviceId: String?, result: @escaping FlutterResult)
    func stopDataStream(deviceId: String?, result: @escaping FlutterResult)
    func startEeg(deviceId: String, result: @escaping FlutterResult)
    func stopEeg(deviceId: String, result: @escaping FlutterResult)
    func startPpg(deviceId: String, result: @escaping FlutterResult)
    func stopPpg(deviceId: String, result: @escaping FlutterResult)
    func startFnir(deviceId: String, result: @escaping FlutterResult)
    func stopFnir(deviceId: String, result: @escaping FlutterResult)
    func startEegQuality(deviceId: String, result: @escaping FlutterResult)
    func stopEegQuality(deviceId: String, result: @escaping FlutterResult)
    func startPpgQuality(deviceId: String, result: @escaping FlutterResult)
    func stopPpgQuality(deviceId: String, result: @escaping FlutterResult)
    func startFnirQuality(deviceId: String, result: @escaping FlutterResult)
    func stopFnirQuality(deviceId: String, result: @escaping FlutterResult)
    func startArtifacts(deviceId: String, result: @escaping FlutterResult)
    func stopArtifacts(deviceId: String, result: @escaping FlutterResult)
    func startHsiPrecision(deviceId: String, result: @escaping FlutterResult)
    func stopHsiPrecision(deviceId: String, result: @escaping FlutterResult)
    func startBandPowers(deviceId: String, result: @escaping FlutterResult)
    func stopBandPowers(deviceId: String, result: @escaping FlutterResult)
    func startEegDerived(deviceId: String, result: @escaping FlutterResult)
    func stopEegDerived(deviceId: String, result: @escaping FlutterResult)
    func startQuantization(deviceId: String, result: @escaping FlutterResult)
    func stopQuantization(deviceId: String, result: @escaping FlutterResult)
    func getSupportedPresets(deviceId: String, result: @escaping FlutterResult)
    func getCurrentPreset(deviceId: String, result: @escaping FlutterResult)
    func setPreset(deviceId: String, presetName: String, result: @escaping FlutterResult)
    func getDeviceInfo(deviceId: String?, result: @escaping FlutterResult)
    func getAllDeviceInfo(result: @escaping FlutterResult)
}
