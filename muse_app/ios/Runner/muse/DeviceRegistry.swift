import Foundation

/// Device registry and management for tracking discovered and connected devices
class DeviceRegistry {
    private var discoveredDevices: [String: IXNMuse] = [:]
    private var connectedDevices: [String: IXNMuse] = [:]
    
    /// Add a discovered device to the registry
    func addDiscoveredDevice(_ device: IXNMuse, deviceId: String) {
        discoveredDevices[deviceId] = device
        MuseLogger.info("Added discovered device: \(deviceId)", tag: "DeviceRegistry")
    }
    
    /// Remove a discovered device from the registry
    func removeDiscoveredDevice(deviceId: String) {
        discoveredDevices.removeValue(forKey: deviceId)
        MuseLogger.info("Removed discovered device: \(deviceId)", tag: "DeviceRegistry")
    }
    
    /// Get a discovered device by ID
    func getDiscoveredDevice(deviceId: String) -> IXNMuse? {
        return discoveredDevices[deviceId]
    }
    
    /// Get all discovered devices
    func getAllDiscoveredDevices() -> [String: IXNMuse] {
        return discoveredDevices
    }
    
    /// Add a connected device to the registry
    func addConnectedDevice(_ device: IXNMuse, deviceId: String) {
        connectedDevices[deviceId] = device
        MuseLogger.info("Added connected device: \(deviceId)", tag: "DeviceRegistry")
    }
    
    /// Remove a connected device from the registry
    func removeConnectedDevice(deviceId: String) {
        connectedDevices.removeValue(forKey: deviceId)
        MuseLogger.info("Removed connected device: \(deviceId)", tag: "DeviceRegistry")
    }
    
    /// Get a connected device by ID
    func getConnectedDevice(deviceId: String) -> IXNMuse? {
        return connectedDevices[deviceId]
    }
    
    /// Get all connected devices
    func getAllConnectedDevices() -> [String: IXNMuse] {
        return connectedDevices
    }
    
    /// Check if a device is connected
    func isDeviceConnected(deviceId: String) -> Bool {
        return connectedDevices[deviceId] != nil
    }
    
    /// Clear all devices (useful for cleanup)
    func clearAll() {
        discoveredDevices.removeAll()
        connectedDevices.removeAll()
        MuseLogger.info("Cleared all devices from registry", tag: "DeviceRegistry")
    }
    
    /// Get device count
    func getDiscoveredDeviceCount() -> Int {
        return discoveredDevices.count
    }
    
    func getConnectedDeviceCount() -> Int {
        return connectedDevices.count
    }
}
