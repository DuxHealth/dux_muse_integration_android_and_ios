import Foundation

/// Adapter class implementing Muse SDK listener protocol for device discovery
class MuseListenerAdapter: NSObject, IXNMuseListener {
    private let museService: MuseService
    private let deviceRegistry: DeviceRegistry
    private let deviceInfoMapper: DeviceInfoMapper
    private let emitter: EventEmitter
    
    init(museService: MuseService, deviceRegistry: DeviceRegistry, deviceInfoMapper: DeviceInfoMapper, emitter: EventEmitter) {
        self.museService = museService
        self.deviceRegistry = deviceRegistry
        self.deviceInfoMapper = deviceInfoMapper
        self.emitter = emitter
        super.init()
    }
    
    /// Called when the list of Muses detected by MuseManager has changed
    func museListChanged() {
        print("MuseListenerAdapter: museListChanged() called")
        MuseLogger.info("Muse list changed - discovering devices", tag: "MuseListenerAdapter")
        
        // Get the current list of discovered devices
        guard let museManager = museService.getMuseManager() else {
            print("MuseListenerAdapter: MuseManager not available for device discovery")
            MuseLogger.warn("MuseManager not available for device discovery", tag: "MuseListenerAdapter")
            return
        }
        
        let discoveredMuses = museManager.getMuses()
        print("MuseListenerAdapter: Found \(discoveredMuses.count) devices")
        MuseLogger.info("Found \(discoveredMuses.count) devices", tag: "MuseListenerAdapter")
        
        // Convert discovered devices to device info maps
        let deviceInfos = discoveredMuses.map { muse in
            return DeviceInfoMapper.build(muse, includeExtendedInfo: true)
        }
        
        // Emit device discovery event
        emitter.emitEvent(type: "deviceDiscovery", data: [
            "devices": deviceInfos,
            "totalCount": deviceInfos.count,
            "scanActive": museService.getScanningState(),
            "timestamp": Int64(Date().timeIntervalSince1970 * 1000)
        ])
        
        MuseLogger.info("Emitted device discovery event with \(deviceInfos.count) devices", tag: "MuseListenerAdapter")
    }
}
