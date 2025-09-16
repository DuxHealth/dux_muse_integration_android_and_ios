import Foundation

/// Registry class for managing Muse device instances.
/// Provides a centralized way to store, retrieve, and manage Muse device objects.
public class DeviceRegistry {
    private let deviceInstances = NSMutableDictionary()
    private var museManager: IXNMuseManagerIos?
    
    /// Sets the MuseManager instance for device creation operations.
    /// 
    /// - Parameter manager: The IXNMuseManagerIos instance to use
    func setMuseManager(_ manager: IXNMuseManagerIos) {
        museManager = manager
    }
    
    /// Gets a Muse device instance by its ID.
    /// 
    /// - Parameter deviceId: The device ID to retrieve
    /// - Returns: The Muse device instance or nil if not found
    func get(_ deviceId: String) -> IXNMuse? {
        return deviceInstances[deviceId] as? IXNMuse
    }
    
    /// Gets a Muse device instance by its ID.
    /// Alias for get() to match Kotlin API.
    /// 
    /// - Parameter deviceId: The device ID to retrieve
    /// - Returns: The Muse device instance or nil if not found
    func getDevice(deviceId: String) -> IXNMuse? {
        return get(deviceId)
    }
    
    /// Checks if a device is currently connected.
    /// 
    /// - Parameter deviceId: The device ID to check
    /// - Returns: true if the device is connected, false otherwise
    func isConnected(deviceId: String) -> Bool {
        // TODO: Implement actual connection state checking
        // For now, return true if device exists in registry
        return contains(deviceId)
    }
    
    /// Stores a Muse device instance in the registry.
    /// 
    /// - Parameters:
    ///   - deviceId: The device ID to associate with the device
    ///   - muse: The Muse device instance to store
    func put(_ deviceId: String, muse: IXNMuse) {
        deviceInstances[deviceId] = muse
    }
    
    /// Removes a Muse device instance from the registry.
    /// 
    /// - Parameter deviceId: The device ID to remove
    /// - Returns: The removed Muse device instance or nil if not found
    func remove(_ deviceId: String) -> IXNMuse? {
        let removed = deviceInstances[deviceId] as? IXNMuse
        deviceInstances.removeObject(forKey: deviceId)
        return removed
    }
    
    /// Checks if a device ID exists in the registry.
    /// 
    /// - Parameter deviceId: The device ID to check
    /// - Returns: true if the device ID exists, false otherwise
    func contains(_ deviceId: String) -> Bool {
        return deviceInstances[deviceId] != nil
    }
    
    /// Gets all device IDs in the registry.
    /// 
    /// - Returns: Set of all device IDs
    func keys() -> Set<String> {
        return Set(deviceInstances.allKeys.compactMap { $0 as? String })
    }
    
    /// Gets all Muse device instances in the registry.
    /// 
    /// - Returns: Collection of all Muse device instances
    func values() -> [IXNMuse] {
        return deviceInstances.allValues.compactMap { $0 as? IXNMuse }
    }
    
    /// Clears all device instances from the registry.
    func clear() {
        deviceInstances.removeAllObjects()
    }
    
    /// Gets an existing Muse device instance or creates a new one if it doesn't exist.
    /// Searches the MuseManager for the device and adds it to the registry if found.
    /// 
    /// - Parameter deviceId: The device ID to get or create
    /// - Returns: The Muse device instance or nil if not found/created
    func getOrCreate(_ deviceId: String) -> IXNMuse? {
        // Return existing device if found
        if let existingDevice = deviceInstances[deviceId] as? IXNMuse {
            return existingDevice
        }
        
        // Try to find device in MuseManager
        guard let manager = museManager else {
            MuseLogger.warn("MuseManager not set; cannot create device for \(deviceId)", tag: "DeviceRegistry")
            return nil
        }
        
        do {
            let muses = manager.getMuses()
            if let muse = muses.first(where: { $0.getMacAddress() == deviceId }) {
                deviceInstances[deviceId] = muse
                return muse
            }
        } catch {
            MuseLogger.error("Error creating device for \(deviceId): \(error.localizedDescription)", tag: "DeviceRegistry")
        }
        
        return nil
    }
}
