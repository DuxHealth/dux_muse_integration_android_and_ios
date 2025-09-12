import Flutter
import Foundation

/// Temporary compatibility layer to preserve current behavior while FlutterBridge is introduced.
/// This will delegate to FlutterBridge and be phased out.
class MuseChannelHandler: NSObject, FlutterStreamHandler {
    
    private let flutterBridge: FlutterBridge
    private let museService: MuseService
    private let deviceRegistry: DeviceRegistry
    private let deviceInfoMapper: DeviceInfoMapper
    private let permissionManager: PermissionManager
    
    init(messenger: FlutterBinaryMessenger) {
        // Initialize components
        self.deviceRegistry = DeviceRegistry()
        self.deviceInfoMapper = DeviceInfoMapper()
        self.permissionManager = PermissionManager()
        self.museService = MuseService(
            emitter: self,
            deviceRegistry: deviceRegistry,
            deviceInfoMapper: deviceInfoMapper,
            permissionManager: permissionManager
        )
        
        // Initialize FlutterBridge with callbacks
        self.flutterBridge = FlutterBridge(
            messenger: messenger,
            permissions: permissionManager,
            callbacks: museService
        )
        
        super.init()
    }
    
    // MARK: - EventEmitter Protocol
    func emitEvent(type: String, data: [String: Any]) {
        flutterBridge.emitEvent(type: type, data: data)
    }
}

// MARK: - FlutterStreamHandler
extension MuseChannelHandler: FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        return flutterBridge.onListen(withArguments: arguments, eventSink: events)
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        return flutterBridge.onCancel(withArguments: arguments)
    }
}
