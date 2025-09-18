import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  
  // Keep a strong reference to the Muse channel handler
  private var museChannelHandler: MuseChannelHandler?
  
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    
    // Register Muse channel handler
    guard let controller = window?.rootViewController as? FlutterViewController else {
      fatalError("rootViewController is not of type FlutterViewController")
    }
    
    // Create and retain the Muse channel handler (now using new architecture)
    self.museChannelHandler = MuseChannelHandler(messenger: controller.binaryMessenger, appDelegate: self)
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
  
  /// Initializes the Muse SDK with permission validation.
  /// Equivalent to Android MainActivity.initializeMuseSDK().
  /// 
  /// - Parameter result: The Flutter result callback
  func initializeMuseSDK(result: @escaping FlutterResult) {
    print("AppDelegate: initializeMuseSDK called")
    
    // Validate permissions first (iOS equivalent of Android permission check)
    print("AppDelegate: Validating permissions...")
    guard museChannelHandler?.validatePermissions() == true else {
      print("AppDelegate: Permission validation failed")
      result(FlutterError(
        code: "PERMISSION_DENIED",
        message: "Required permissions not granted",
        details: nil
      ))
      return
    }
    
    print("AppDelegate: Permissions validated, delegating to MuseChannelHandler")
    // Delegate to MuseService for actual initialization
    let success = museChannelHandler?.initializeMuseService() ?? false
    print("AppDelegate: MuseChannelHandler returned success: \(success)")
    result(success)
  }
  
  /// Starts device scanning with state validation.
  /// Equivalent to Android MainActivity.startDeviceScan().
  /// 
  /// - Parameter result: The Flutter result callback
  func startDeviceScan(result: @escaping FlutterResult) {
    print("AppDelegate: startDeviceScan called")
    
    // Validate state before starting scan (matching Android behavior)
    print("AppDelegate: Checking if SDK is initialized...")
    guard museChannelHandler?.isInitialized() == true else {
      print("AppDelegate: SDK not initialized, returning error")
      result(FlutterError(
        code: "SDK_NOT_INITIALIZED",
        message: "Muse SDK not initialized",
        details: nil
      ))
      return
    }
    
    print("AppDelegate: SDK is initialized, delegating to MuseChannelHandler")
    // Delegate to MuseService for actual scanning
    let success = museChannelHandler?.startDeviceScan() ?? false
    print("AppDelegate: MuseChannelHandler returned success: \(success)")
    result(success)
  }
  
  /// Stops device scanning.
  /// Equivalent to Android MainActivity.stopDeviceScan().
  /// 
  /// - Parameter result: The Flutter result callback
  func stopDeviceScan(result: @escaping FlutterResult) {
    print("AppDelegate: stopDeviceScan called")
    
    // Delegate to MuseService for actual scan stopping
    let success = museChannelHandler?.stopDeviceScan() ?? false
    print("AppDelegate: MuseChannelHandler returned success: \(success)")
    result(success)
  }
}
