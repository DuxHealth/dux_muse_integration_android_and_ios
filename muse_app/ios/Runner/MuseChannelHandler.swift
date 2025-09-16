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
    
    // MARK: - Initialization
    
    init(messenger: FlutterBinaryMessenger) {
        // Initialize FlutterBridge with its own dependencies
        let permissionManager = PermissionManager()
        let deviceRegistry = DeviceRegistry()
        let deviceInfoMapper = DeviceInfoMapper()
        
        // Initialize MuseService first
        let museService = MuseService(emitter: nil) // Will be set after FlutterBridge creation
        
        self.flutterBridge = FlutterBridge(
            messenger: messenger,
            permissions: permissionManager,
            callbacks: museService
        )
        
        super.init()
        
        // Set FlutterBridge as emitter for MuseService
        museService.setEmitter(flutterBridge)
    }
    
    // MARK: - FlutterStreamHandler Implementation
    
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        return flutterBridge.onListen(withArguments: arguments, eventSink: events)
    }
    
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        return flutterBridge.onCancel(withArguments: arguments)
    }
}
