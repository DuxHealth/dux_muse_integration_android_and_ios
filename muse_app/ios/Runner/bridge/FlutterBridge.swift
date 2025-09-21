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
///   - appDelegate: The app delegate for handling SDK initialization (optional)
public class FlutterBridge: NSObject, FlutterStreamHandler, EventEmitter {
    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel
    private let permissions: PermissionManager
    private let callbacks: Callbacks
    private weak var appDelegate: AppDelegate?
    private var eventSink: FlutterEventSink?
    
    init(messenger: FlutterBinaryMessenger, permissions: PermissionManager, callbacks: Callbacks, appDelegate: AppDelegate? = nil) {
        self.methodChannel = FlutterMethodChannel(name: Constants.Channels.METHODS, binaryMessenger: messenger)
        self.eventChannel = FlutterEventChannel(name: Constants.Channels.EVENTS, binaryMessenger: messenger)
        self.permissions = permissions
        self.callbacks = callbacks
        self.appDelegate = appDelegate
        
        super.init()
        
        setupMethodChannel()
        eventChannel.setStreamHandler(self)
    }
    
    /// Binds the Flutter bridge by setting up method and event channels.
    /// Configures method call handlers and event stream handlers for Flutter communication.
    /// Reports initial permission status to Flutter upon binding.
    public func bind() {
        MuseLogger.debug("Binding FlutterBridge", tag: "FlutterBridge")
        
        setupMethodChannel()
        eventChannel.setStreamHandler(self)
        
        MuseLogger.debug("FlutterBridge binding complete", tag: "FlutterBridge")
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
        case Constants.Methods.INITIALIZE_SDK:
            // Route through AppDelegate for permission validation (matching Android flow)
            MuseLogger.info("FlutterBridge: INITIALIZE_SDK called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to initializeMuseSDK", tag: "FlutterBridge")
                appDelegate.initializeMuseSDK(result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.initializeSdk(result: result)
            }
        case Constants.Methods.START_DEVICE_SCAN:
            // Route through AppDelegate for state validation (matching Android flow)
            MuseLogger.info("FlutterBridge: START_DEVICE_SCAN called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to startDeviceScan", tag: "FlutterBridge")
                appDelegate.startDeviceScan(result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.startDeviceScan(result: result)
            }
        case Constants.Methods.STOP_DEVICE_SCAN:
            // Route through AppDelegate (matching Android flow)
            MuseLogger.info("FlutterBridge: STOP_DEVICE_SCAN called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to stopDeviceScan", tag: "FlutterBridge")
                appDelegate.stopDeviceScan(result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.stopDeviceScan(result: result)
            }
        case Constants.Methods.CONNECT_DEVICE:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            // Route through AppDelegate for state validation (matching Android flow)
            MuseLogger.info("FlutterBridge: CONNECT_DEVICE called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to connectDevice", tag: "FlutterBridge")
                appDelegate.connectDevice(deviceId: deviceId, result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.connectDevice(deviceId: deviceId, result: result)
            }
        case Constants.Methods.DISCONNECT_DEVICE:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            // Route through AppDelegate (matching Android flow)
            MuseLogger.info("FlutterBridge: DISCONNECT_DEVICE called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to disconnectDevice", tag: "FlutterBridge")
                appDelegate.disconnectDevice(deviceId: deviceId, result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.disconnectDevice(deviceId: deviceId, result: result)
            }
        case Constants.Methods.START_DATA_STREAM:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startDataStream(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_DATA_STREAM:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopDataStream(deviceId: deviceId, result: result)
        case Constants.Methods.START_EEG:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startEeg(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_EEG:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopEeg(deviceId: deviceId, result: result)
        case Constants.Methods.START_PPG:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startPpg(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_PPG:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopPpg(deviceId: deviceId, result: result)
        case Constants.Methods.START_FNIR:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startFnir(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_FNIR:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopFnir(deviceId: deviceId, result: result)
        case Constants.Methods.START_EEG_QUALITY:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startEegQuality(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_EEG_QUALITY:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopEegQuality(deviceId: deviceId, result: result)
        case Constants.Methods.START_PPG_QUALITY:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startPpgQuality(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_PPG_QUALITY:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopPpgQuality(deviceId: deviceId, result: result)
        case Constants.Methods.START_FNIR_QUALITY:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startFnirQuality(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_FNIR_QUALITY:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopFnirQuality(deviceId: deviceId, result: result)
        case Constants.Methods.START_ARTIFACTS:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startArtifacts(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_ARTIFACTS:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopArtifacts(deviceId: deviceId, result: result)
        case Constants.Methods.START_HSI_PRECISION:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startHsiPrecision(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_HSI_PRECISION:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopHsiPrecision(deviceId: deviceId, result: result)
        case Constants.Methods.START_BAND_POWERS:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startBandPowers(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_BAND_POWERS:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopBandPowers(deviceId: deviceId, result: result)
        case Constants.Methods.START_EEG_DERIVED:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startEegDerived(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_EEG_DERIVED:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopEegDerived(deviceId: deviceId, result: result)
        case Constants.Methods.START_QUANTIZATION:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.startQuantization(deviceId: deviceId, result: result)
        case Constants.Methods.STOP_QUANTIZATION:
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result(false)
                return
            }
            callbacks.stopQuantization(deviceId: deviceId, result: result)
        case Constants.Methods.GET_DEVICE_INFO:
            guard let args = call.arguments as? [String: Any] else {
                result([:])
                return
            }
            let deviceId = args["deviceId"] as? String
            // Route through AppDelegate for state validation (matching Android flow)
            MuseLogger.info("FlutterBridge: GET_DEVICE_INFO called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to getDeviceInfo", tag: "FlutterBridge")
                appDelegate.getDeviceInfo(deviceId: deviceId, result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.getDeviceInfo(deviceId: deviceId, result: result)
            }
        case Constants.Methods.GET_ALL_DEVICE_INFO:
            // Route through AppDelegate for state validation (matching Android flow)
            MuseLogger.info("FlutterBridge: GET_ALL_DEVICE_INFO called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to getAllDeviceInfo", tag: "FlutterBridge")
                appDelegate.getAllDeviceInfo(result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.getAllDeviceInfo(result: result)
            }
        case Constants.Methods.GET_CURRENT_PRESET:
            guard let args = call.arguments as? [String: Any] else {
                result(nil)
                return
            }
            let deviceId = args["deviceId"] as? String
            // Route through AppDelegate for state validation (matching Android flow)
            MuseLogger.info("FlutterBridge: GET_CURRENT_PRESET called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to getCurrentPreset", tag: "FlutterBridge")
                appDelegate.getCurrentPreset(deviceId: deviceId, result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.getCurrentPreset(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.SET_PRESET:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            let presetName = args["presetName"] as? String
            // Route through AppDelegate for state validation (matching Android flow)
            MuseLogger.info("FlutterBridge: SET_PRESET called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                MuseLogger.info("FlutterBridge: AppDelegate available, delegating to setPreset", tag: "FlutterBridge")
                appDelegate.setPreset(deviceId: deviceId, presetName: presetName, result: result)
            } else {
                // Fallback to direct callback if no AppDelegate available
                MuseLogger.warn("FlutterBridge: No AppDelegate available, using fallback callback", tag: "FlutterBridge")
                callbacks.setPreset(deviceId: deviceId ?? "", presetName: presetName ?? "", result: result)
            }
        // EEG packets
        case Constants.Methods.START_EEG:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_EEG called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startEeg(deviceId: deviceId, result: result)
            } else {
                callbacks.startEeg(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_EEG:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_EEG called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopEeg(deviceId: deviceId, result: result)
            } else {
                callbacks.stopEeg(deviceId: deviceId ?? "", result: result)
            }
        // PPG packets
        case Constants.Methods.START_PPG:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_PPG called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startPpg(deviceId: deviceId, result: result)
            } else {
                callbacks.startPpg(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_PPG:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_PPG called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopPpg(deviceId: deviceId, result: result)
            } else {
                callbacks.stopPpg(deviceId: deviceId ?? "", result: result)
            }
        // fNIRS (OPTICS) packets
        case Constants.Methods.START_FNIR:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_FNIR called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startFnir(deviceId: deviceId, result: result)
            } else {
                callbacks.startFnir(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_FNIR:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_FNIR called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopFnir(deviceId: deviceId, result: result)
            } else {
                callbacks.stopFnir(deviceId: deviceId ?? "", result: result)
            }
        // EEG quality packets
        case Constants.Methods.START_EEG_QUALITY:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_EEG_QUALITY called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startEegQuality(deviceId: deviceId, result: result)
            } else {
                callbacks.startEegQuality(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_EEG_QUALITY:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_EEG_QUALITY called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopEegQuality(deviceId: deviceId, result: result)
            } else {
                callbacks.stopEegQuality(deviceId: deviceId ?? "", result: result)
            }
        // PPG quality packets
        case Constants.Methods.START_PPG_QUALITY:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_PPG_QUALITY called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startPpgQuality(deviceId: deviceId, result: result)
            } else {
                callbacks.startPpgQuality(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_PPG_QUALITY:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_PPG_QUALITY called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopPpgQuality(deviceId: deviceId, result: result)
            } else {
                callbacks.stopPpgQuality(deviceId: deviceId ?? "", result: result)
            }
        // Artifacts packets
        case Constants.Methods.START_ARTIFACTS:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_ARTIFACTS called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startArtifacts(deviceId: deviceId, result: result)
            } else {
                callbacks.startArtifacts(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_ARTIFACTS:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_ARTIFACTS called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopArtifacts(deviceId: deviceId, result: result)
            } else {
                callbacks.stopArtifacts(deviceId: deviceId ?? "", result: result)
            }
        // HSI precision packets
        case Constants.Methods.START_HSI_PRECISION:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_HSI_PRECISION called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startHsiPrecision(deviceId: deviceId, result: result)
            } else {
                callbacks.startHsiPrecision(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_HSI_PRECISION:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_HSI_PRECISION called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopHsiPrecision(deviceId: deviceId, result: result)
            } else {
                callbacks.stopHsiPrecision(deviceId: deviceId ?? "", result: result)
            }
        // Band powers packets
        case Constants.Methods.START_BAND_POWERS:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_BAND_POWERS called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startBandPowers(deviceId: deviceId, result: result)
            } else {
                callbacks.startBandPowers(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_BAND_POWERS:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_BAND_POWERS called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopBandPowers(deviceId: deviceId, result: result)
            } else {
                callbacks.stopBandPowers(deviceId: deviceId ?? "", result: result)
            }
        // EEG derived packets
        case Constants.Methods.START_EEG_DERIVED:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_EEG_DERIVED called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startEegDerived(deviceId: deviceId, result: result)
            } else {
                callbacks.startEegDerived(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_EEG_DERIVED:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_EEG_DERIVED called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopEegDerived(deviceId: deviceId, result: result)
            } else {
                callbacks.stopEegDerived(deviceId: deviceId ?? "", result: result)
            }
        // Quantization packets
        case Constants.Methods.START_QUANTIZATION:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: START_QUANTIZATION called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.startQuantization(deviceId: deviceId, result: result)
            } else {
                callbacks.startQuantization(deviceId: deviceId ?? "", result: result)
            }
        case Constants.Methods.STOP_QUANTIZATION:
            guard let args = call.arguments as? [String: Any] else {
                result(false)
                return
            }
            let deviceId = args["deviceId"] as? String
            MuseLogger.info("FlutterBridge: STOP_QUANTIZATION called - routing to AppDelegate", tag: "FlutterBridge")
            if let appDelegate = appDelegate {
                appDelegate.stopQuantization(deviceId: deviceId, result: result)
            } else {
                callbacks.stopQuantization(deviceId: deviceId ?? "", result: result)
            }
        // TODO: Remove these non-parity methods for strict Kotlin alignment
        case "scanDevices":
            callbacks.scanDevices(result: result)
        case "getSupportedPresets":
            guard let args = call.arguments as? [String: Any],
                  let deviceId = args["deviceId"] as? String else {
                result([])
                return
            }
            callbacks.getSupportedPresets(deviceId: deviceId, result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    /// Emits an event to Flutter
    public func emitEvent(type: String, data: [String: Any]) {
        MainThread.post { [weak self] in
            guard let eventSink = self?.eventSink else {
                MuseLogger.warn("Event sink not available, cannot emit event: \(type)", tag: "FlutterBridge")
                return
            }
            
            let payload = [
                "type": type,
                "data": data
            ]
            eventSink(payload)
        }
    }
    
    /// Emits an event with the specified type and data.
    /// Matches Android FlutterBridge.emit() pattern exactly.
    public func emit(type: String, data: [String: Any]) {
        MainThread.post { [weak self] in
            guard let eventSink = self?.eventSink else {
                MuseLogger.warn("Event sink not available, cannot emit event: \(type)", tag: "FlutterBridge")
                return
            }
            
            // Log event emission (matching Android behavior)
            MuseLogger.debug("Emitting event: \(type) with data: \(data)", tag: "FlutterBridge")
            
            let payload: [String: Any] = [
                "type": type,
                "data": data
            ]
            
            eventSink(payload)
        }
    }

    public func setEventSink(_ eventSink: FlutterEventSink?) {
        self.eventSink = eventSink
    }
    
    // MARK: - FlutterStreamHandler Implementation
    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        MuseLogger.debug("EventChannel onListen called", tag: "FlutterBridge")
        self.eventSink = events
        
        do {
            // Report current permission status immediately (matching Android behavior)
            let status = permissions.permissionsStatus()
            let allGranted = status.values.allSatisfy { $0 }
            MuseLogger.debug("Permission status: \(status), allGranted: \(allGranted)", tag: "FlutterBridge")
            
            let payload: [String: Any] = [
                "type": Constants.EventTypes.PERMISSION_STATUS,
                "data": [
                    "allGranted": allGranted,
                    "permissions": status
                ]
            ]
            events(payload)
        } catch {
            MuseLogger.error("Error reporting permission status: \(error.localizedDescription)", tag: "FlutterBridge")
        }
        
        return nil
    }
    
    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        MuseLogger.debug("EventChannel onCancel called", tag: "FlutterBridge")
        self.eventSink = nil
        return nil
    }
}

// MARK: - Callbacks Protocol
public protocol Callbacks {
    func initializeSdk(result: @escaping FlutterResult)
    func startDeviceScan(result: @escaping FlutterResult)
    func stopDeviceScan(result: @escaping FlutterResult)
    func scanDevices(result: @escaping FlutterResult)
    func connectDevice(deviceId: String, result: @escaping FlutterResult)
    func disconnectDevice(deviceId: String?, result: @escaping FlutterResult)
    func startDataStream(deviceId: String, result: @escaping FlutterResult)
    func stopDataStream(deviceId: String, result: @escaping FlutterResult)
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
