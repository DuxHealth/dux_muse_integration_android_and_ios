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
    
    func receiveError(_ error: IXNError, muse: IXNMuse?) {
        let deviceId = muse.map { convertUuidToMacAddress($0.getMacAddress()) } ?? "unknown"
        
        MuseLogger.error("Muse error received: \(error.type) - \(error.info)", tag: "ErrorListenerAdapter")
        
        // Map error type to our error categories
        let errorType: String
        let operation: String?
        
        switch error.type {
        case .failure:
            errorType = "connectionError"
            operation = "connect"
        case .timeout:
            errorType = "timeoutError"
            operation = "operation"
        case .overloaded:
            errorType = "resourceError"
            operation = "operation"
        case .unimplemented:
            errorType = "unimplementedError"
            operation = "operation"
        @unknown default:
            errorType = "unknownError"
            operation = nil
        }
        
        emitter.emit(type: errorType, data: [
            "code": String(error.type.rawValue),
            "message": error.info,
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
