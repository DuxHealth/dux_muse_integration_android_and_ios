import Foundation
import Foundation

/// Adapter class implementing Muse SDK error listener protocol
class ErrorListenerAdapter: NSObject, IXNMuseErrorListener {
    private let museService: MuseService
    private let deviceRegistry: DeviceRegistry
    private let emitter: EventEmitter
    
    init(museService: MuseService, deviceRegistry: DeviceRegistry, emitter: EventEmitter) {
        self.museService = museService
        self.deviceRegistry = deviceRegistry
        self.emitter = emitter
        super.init()
    }
    
    func receive(_ error: IXNMuseError, muse: IXNMuse?) {
        let deviceId = muse?.getMacAddress().map { convertUuidToMacAddress($0) } ?? "unknown"
        
        MuseLogger.error("Muse error received: \(error.errorType) - \(error.errorMessage)", tag: "ErrorListenerAdapter")
        
        // Map error type to our error categories
        let errorType: String
        let operation: String?
        
        switch error.errorType {
        case .connectionFailed:
            errorType = "connectionError"
            operation = "connect"
        case .disconnectionFailed:
            errorType = "connectionError"
            operation = "disconnect"
        case .scanFailed:
            errorType = "scanError"
            operation = "scan"
        case .discoveryFailed:
            errorType = "discoveryError"
            operation = "discovery"
        default:
            errorType = "unknownError"
            operation = nil
        }
        
        emitter.emitEvent(type: errorType, data: [
            "code": String(error.errorType.rawValue),
            "message": error.errorMessage,
            "deviceId": deviceId,
            "operation": operation ?? Constants.Operations.UNKNOWN_OPERATION,
            "timestamp": Int64(Date().timeIntervalSince1970 * 1000)
        ])
    }
    
    /// Converts UUID from SDK to MAC address format
    private func convertUuidToMacAddress(_ uuid: String) -> String {
        // Remove hyphens and convert to MAC format
        let cleanUuid = uuid.replacingOccurrences(of: "-", with: "")
        let macAddress = String(cleanUuid.prefix(12))
        
        // Format as MAC address (XX:XX:XX:XX:XX:XX)
        var formatted = ""
        for (index, char) in macAddress.enumerated() {
            if index > 0 && index % 2 == 0 {
                formatted += ":"
            }
            formatted += String(char)
        }
        
        return formatted.uppercased()
    }
}
