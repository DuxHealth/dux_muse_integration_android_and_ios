import Foundation
import CoreBluetooth

/// iOS-tailored permission manager for handling runtime permissions
class PermissionManager {
    
    /// Check if Bluetooth permissions are available
    func hasBluetoothPermission() -> Bool {
        // On iOS, Bluetooth permissions are handled through Info.plist
        // and the system automatically prompts when needed
        return true
    }
    
    /// Request Bluetooth permissions (iOS handles this automatically)
    func requestBluetoothPermission(completion: @escaping (Bool) -> Void) {
        // iOS handles Bluetooth permissions automatically when needed
        // Just return true as the permission is granted through Info.plist
        completion(true)
    }
    
    /// Check if location permissions are available (not needed for Muse)
    func hasLocationPermission() -> Bool {
        // Muse doesn't require location permissions
        return true
    }
    
    /// Request location permissions (not needed for Muse)
    func requestLocationPermission(completion: @escaping (Bool) -> Void) {
        // Muse doesn't require location permissions
        completion(true)
    }
    
    /// Check if all required permissions are available
    func hasAllRequiredPermissions() -> Bool {
        return hasBluetoothPermission() && hasLocationPermission()
    }
    
    /// Request all required permissions
    func requestAllRequiredPermissions(completion: @escaping (Bool) -> Void) {
        // For Muse, we only need Bluetooth which is handled automatically
        completion(true)
    }
    
    /// Get permission status for debugging
    func getPermissionStatus() -> [String: Bool] {
        return [
            "bluetooth": hasBluetoothPermission(),
            "location": hasLocationPermission(),
            "allRequired": hasAllRequiredPermissions()
        ]
    }
}
