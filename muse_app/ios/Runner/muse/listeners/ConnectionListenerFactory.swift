import Foundation

/// Type alias for connection status change handlers.
/// 
/// - Parameters:
///   - deviceId: The ID of the device whose connection status changed
///   - muse: The Muse device instance
public typealias ConnectionStatusHandler = (String, IXNMuse) -> Void

/// Factory object for creating MuseConnectionListener instances.
/// Provides a convenient way to create connection listeners with custom status handlers.
public class ConnectionListenerFactory {
    
    /// Creates a MuseConnectionListener with a custom status handler.
    /// 
    /// - Parameters:
    ///   - deviceId: The device ID to associate with this listener
    ///   - onStatus: The handler to call when connection status changes
    /// - Returns: A configured MuseConnectionListener instance
    public static func create(deviceId: String, onStatus: @escaping ConnectionStatusHandler) -> IXNMuseConnectionListener {
        return ConnectionListener(deviceId: deviceId, onStatus: onStatus)
    }
}

/// Private implementation of MuseConnectionListener
private class ConnectionListener: NSObject, IXNMuseConnectionListener {
    private let deviceId: String
    private let onStatus: ConnectionStatusHandler
    
    init(deviceId: String, onStatus: @escaping ConnectionStatusHandler) {
        self.deviceId = deviceId
        self.onStatus = onStatus
        super.init()
    }
    
    func receive(_ packet: IXNMuseConnectionPacket?, muse: IXNMuse?) {
        guard let muse = muse else { return }
        onStatus(deviceId, muse)
    }
}
