import Foundation

/// Type alias for error handlers.
/// 
/// - Parameters:
///   - deviceId: The ID of the device that encountered an error
///   - code: The error code
///   - info: Additional error information
public typealias ErrorHandler = (String, String, String?) -> Void

/// Factory object for creating MuseErrorListener instances.
/// Provides a convenient way to create error listeners with custom error handlers.
public class ErrorListenerFactory {
    
    /// Creates a MuseErrorListener with a custom error handler.
    /// 
    /// - Parameters:
    ///   - deviceId: The device ID to associate with this listener
    ///   - onError: The handler to call when an error occurs
    /// - Returns: A configured MuseErrorListener instance
    public static func create(deviceId: String, onError: @escaping ErrorHandler) -> IXNMuseErrorListener {
        return ErrorListener(deviceId: deviceId, onError: onError)
    }
}

/// Private implementation of MuseErrorListener
private class ErrorListener: NSObject, IXNMuseErrorListener {
    private let deviceId: String
    private let onError: ErrorHandler
    
    init(deviceId: String, onError: @escaping ErrorHandler) {
        self.deviceId = deviceId
        self.onError = onError
        super.init()
    }
    
    func receiveError(_ error: IXNError, muse: IXNMuse?) {
        // libmuse exposes errorMessage; no safe name property guaranteed
        onError(deviceId, "DEVICE_ERROR", error.info)
    }
}
