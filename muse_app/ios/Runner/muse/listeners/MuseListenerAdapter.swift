import Foundation

/// Adapter class implementing Muse SDK listener protocol for device discovery
class MuseListenerAdapter: NSObject, IXNMuseListener {
    private let museService: MuseService
    private let deviceRegistry: DeviceRegistry
    private let deviceInfoMapper: DeviceInfoMapper
    private let emitter: EventEmitter

    init(
        museService: MuseService, deviceRegistry: DeviceRegistry,
        deviceInfoMapper: DeviceInfoMapper, emitter: EventEmitter
    ) {
        self.museService = museService
        self.deviceRegistry = deviceRegistry
        self.deviceInfoMapper = deviceInfoMapper
        self.emitter = emitter
        super.init()
    }

    /// Called when the list of Muses detected by MuseManager has changed
    func museListChanged() {
        print("MuseListenerAdapter: museListChanged() called at \(Date())")
        MuseLogger.info("Muse list changed - discovering devices", tag: "MuseListenerAdapter")

        // Get the current list of discovered devices
        guard let museManager = museService.getMuseManager() else {
            print("MuseListenerAdapter: MuseManager not available for device discovery")
            MuseLogger.warn(
                "MuseManager not available for device discovery", tag: "MuseListenerAdapter")
            return
        }

        let discoveredMuses = museManager.getMuses()
        print("MuseListenerAdapter: Found \(discoveredMuses.count) devices")
        MuseLogger.info("Found \(discoveredMuses.count) devices", tag: "MuseListenerAdapter")

        // Convert discovered devices to device info maps
        // Don't include connection state in device discovery - ConnectionListenerAdapter handles that
        let deviceInfos = discoveredMuses.map { muse in
            var deviceInfo = DeviceInfoMapper.build(muse, includeExtendedInfo: true)
            // Remove connection state to prevent race condition with ConnectionListenerAdapter
            deviceInfo.removeValue(forKey: "connectionState")
            deviceInfo.removeValue(forKey: "isConnected")
            return deviceInfo
        }

        // CRITICAL FIX: Always emit device discovery event immediately when list changes
        // This ensures devices appear during scanning, not just when scan stops
        let scanActive = museService.getScanningState()
        print(
            "MuseListenerAdapter: Emitting device discovery event with \(deviceInfos.count) devices, scanActive: \(scanActive)"
        )

        // Force immediate emission - this is the key fix for discovery timing
        // Remove DispatchQueue.main.async to ensure immediate emission
        DispatchQueue.main.async { [weak self] in
            self?.emitter.emitEvent(
                type: "deviceDiscovery",
                data: [
                    "devices": deviceInfos,
                    "totalCount": deviceInfos.count,
                    "scanActive": scanActive,
                    "timestamp": Int64(Date().timeIntervalSince1970 * 1000),
                ])
        }
        print("MuseListenerAdapter: Device discovery event emitted immediately at \(Date())")

        MuseLogger.info(
            "Emitted device discovery event with \(deviceInfos.count) devices",
            tag: "MuseListenerAdapter")
    }
}
