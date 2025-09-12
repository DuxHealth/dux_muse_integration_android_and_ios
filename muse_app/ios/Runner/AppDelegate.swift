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
    self.museChannelHandler = MuseChannelHandler(messenger: controller.binaryMessenger)
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
