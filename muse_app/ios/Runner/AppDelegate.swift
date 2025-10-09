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
    self.museChannelHandler = MuseChannelHandler(
      messenger: controller.binaryMessenger, appDelegate: self)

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
      result(
        FlutterError(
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
      result(
        FlutterError(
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

  /// Connects to a specific device with state validation.
  /// Equivalent to Android MainActivity.connectDevice().
  ///
  /// - Parameters:
  ///   - deviceId: The device ID to connect to
  ///   - result: The Flutter result callback
  func connectDevice(deviceId: String, result: @escaping FlutterResult) {
    print("AppDelegate: connectDevice called with deviceId: \(deviceId)")

    // Validate state before connecting (matching Android behavior)
    guard museChannelHandler?.isInitialized() == true else {
      print("AppDelegate: SDK not initialized, returning error")
      result(
        FlutterError(
          code: "SDK_NOT_INITIALIZED",
          message: "Muse SDK not initialized",
          details: nil
        ))
      return
    }

    print("AppDelegate: SDK is initialized, delegating to MuseChannelHandler")
    // Delegate to MuseService for actual connection
    let success = museChannelHandler?.connectDevice(deviceId: deviceId) ?? false
    print("AppDelegate: MuseChannelHandler returned success: \(success)")
    result(success)
  }

  /// Disconnects from a specific device or all devices.
  /// Equivalent to Android MainActivity.disconnectDevice().
  ///
  /// - Parameters:
  ///   - deviceId: The device ID to disconnect from, or nil for all devices
  ///   - result: The Flutter result callback
  func disconnectDevice(deviceId: String?, result: @escaping FlutterResult) {
    print("AppDelegate: disconnectDevice called with deviceId: \(deviceId ?? "nil")")

    // Delegate to MuseService for actual disconnection
    let success = museChannelHandler?.disconnectDevice(deviceId: deviceId) ?? false
    print("AppDelegate: MuseChannelHandler returned success: \(success)")
    result(success)
  }

  /// Gets device information for a specific device with state validation.
  /// Equivalent to Android MainActivity.getDeviceInfo().
  ///
  /// - Parameters:
  ///   - deviceId: The device ID to get info for, or nil for first available device
  ///   - result: The Flutter result callback
  func getDeviceInfo(deviceId: String?, result: @escaping FlutterResult) {
    print("AppDelegate: getDeviceInfo called with deviceId: \(deviceId ?? "nil")")

    // Validate state before getting device info (matching Android behavior)
    guard museChannelHandler?.isInitialized() == true else {
      print("AppDelegate: SDK not initialized, returning error")
      result(
        FlutterError(
          code: "SDK_NOT_INITIALIZED",
          message: "Muse SDK not initialized",
          details: nil
        ))
      return
    }

    print("AppDelegate: SDK is initialized, delegating to MuseChannelHandler")
    // Delegate to MuseService for actual device info retrieval
    if let deviceInfo = museChannelHandler?.getDeviceInfo(deviceId: deviceId) {
      print("AppDelegate: MuseChannelHandler returned device info")
      result(deviceInfo)
    } else {
      print("AppDelegate: Device not found")
      result(
        FlutterError(
          code: "DEVICE_NOT_FOUND",
          message: "Device not found",
          details: nil
        ))
    }
  }

  /// Gets device information for all available devices with state validation.
  /// Equivalent to Android MainActivity.getAllDeviceInfo().
  ///
  /// - Parameter result: The Flutter result callback
  func getAllDeviceInfo(result: @escaping FlutterResult) {
    print("AppDelegate: getAllDeviceInfo called")

    // Validate state before getting device info (matching Android behavior)
    guard museChannelHandler?.isInitialized() == true else {
      print("AppDelegate: SDK not initialized, returning error")
      result(
        FlutterError(
          code: "SDK_NOT_INITIALIZED",
          message: "Muse SDK not initialized",
          details: nil
        ))
      return
    }

    print("AppDelegate: SDK is initialized, delegating to MuseChannelHandler")
    // Delegate to MuseService for actual device info retrieval
    let allDeviceInfo = museChannelHandler?.getAllDeviceInfo() ?? []
    print("AppDelegate: MuseChannelHandler returned \(allDeviceInfo.count) devices")
    result(allDeviceInfo)
  }

  /// Gets current preset for a specific device with state validation.
  /// Equivalent to Android MainActivity.getCurrentPreset().
  ///
  /// - Parameters:
  ///   - deviceId: The device ID to get preset for, or nil for first available device
  ///   - result: The Flutter result callback
  func getCurrentPreset(deviceId: String?, result: @escaping FlutterResult) {
    print("AppDelegate: getCurrentPreset called with deviceId: \(deviceId ?? "nil")")

    // Validate state before getting preset (matching Android behavior)
    guard museChannelHandler?.isInitialized() == true else {
      print("AppDelegate: SDK not initialized, returning error")
      result(
        FlutterError(
          code: "SDK_NOT_INITIALIZED",
          message: "Muse SDK not initialized",
          details: nil
        ))
      return
    }

    print("AppDelegate: SDK is initialized, delegating to MuseChannelHandler")
    // Delegate to MuseService for actual preset retrieval
    if let preset = museChannelHandler?.getCurrentPreset(deviceId: deviceId) {
      print("AppDelegate: MuseChannelHandler returned preset: \(preset)")
      result(preset)
    } else {
      print("AppDelegate: No preset set (returning null)")
      result(nil)  // Return nil instead of error when no preset is set
    }
  }

  /// Sets preset for a specific device with state validation.
  /// Equivalent to Android MainActivity.setPreset().
  ///
  /// - Parameters:
  ///   - deviceId: The device ID to set preset for
  ///   - presetName: The name of the preset to apply
  ///   - result: The Flutter result callback
  func setPreset(deviceId: String?, presetName: String?, result: @escaping FlutterResult) {
    print(
      "AppDelegate: setPreset called with deviceId: \(deviceId ?? "nil"), presetName: \(presetName ?? "nil")"
    )

    // Validate state before setting preset (matching Android behavior)
    guard museChannelHandler?.isInitialized() == true else {
      print("AppDelegate: SDK not initialized, returning error")
      result(
        FlutterError(
          code: "SDK_NOT_INITIALIZED",
          message: "Muse SDK not initialized",
          details: nil
        ))
      return
    }

    guard let presetName = presetName else {
      print("AppDelegate: Preset name is required")
      result(
        FlutterError(
          code: "INVALID_ARGUMENT",
          message: "Preset name is required",
          details: nil
        ))
      return
    }

    print("AppDelegate: SDK is initialized, delegating to MuseChannelHandler")
    // Delegate to MuseService for actual preset setting
    let success = museChannelHandler?.setPreset(deviceId: deviceId, presetName: presetName) ?? false
    if success {
      print("AppDelegate: MuseChannelHandler successfully set preset")
      result(true)
    } else {
      print("AppDelegate: Failed to set preset")
      result(
        FlutterError(
          code: "DEVICE_ERROR_GENERIC",
          message: "Failed to set preset \(presetName)",
          details: nil
        ))
    }
  }
}
