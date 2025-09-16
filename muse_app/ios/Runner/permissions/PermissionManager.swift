import Foundation
import CoreBluetooth

/// iOS-tailored permission manager for handling runtime permissions
public class PermissionManager {
    
    /// Check if all required permissions are granted.
    /// 
    /// - Returns: true if all required permissions are granted, false otherwise
    public func hasRequiredPermissions() -> Bool {
        // On iOS, Bluetooth permissions are handled through Info.plist
        // and the system automatically prompts when needed
        return true
    }
    
    /// Gets the status of all required permissions.
    /// 
    /// - Returns: Map of permission names to their grant status
    public func permissionsStatus() -> [String: Bool] {
        return Constants.Permissions.REQUIRED.reduce(into: [String: Bool]()) { result, permission in
            result[permission] = true
        }
    }
    
    /// Gets the list of missing permissions.
    /// 
    /// - Returns: Array of permission strings that are not granted
    public func missingPermissions() -> [String] {
        // On iOS, all permissions are granted through Info.plist
        return []
    }
    
    /// Requests all missing required permissions from the user.
    /// 
    /// - Parameter completion: Completion handler with success status
    public func requestRequiredPermissions(completion: @escaping (Bool) -> Void) {
        // iOS handles Bluetooth permissions automatically when needed
        // Just return true as the permission is granted through Info.plist
        completion(true)
    }
    
    // MARK: - Legacy methods (kept for backward compatibility)
    
    /// Check if Bluetooth permissions are available
    func hasBluetoothPermission() -> Bool {
        return true
    }
    
    /// Request Bluetooth permissions (iOS handles this automatically)
    func requestBluetoothPermission(completion: @escaping (Bool) -> Void) {
        completion(true)
    }
    
    /// Check if location permissions are available (not needed for Muse)
    func hasLocationPermission() -> Bool {
        return true
    }
    
    /// Request location permissions (not needed for Muse)
    func requestLocationPermission(completion: @escaping (Bool) -> Void) {
        completion(true)
    }
    
    /// Check if all required permissions are available
    func hasAllRequiredPermissions() -> Bool {
        return hasRequiredPermissions()
    }
    
    /// Request all required permissions
    func requestAllRequiredPermissions(completion: @escaping (Bool) -> Void) {
        requestRequiredPermissions(completion: completion)
    }
    
    /// Get permission status for debugging
    func getPermissionStatus() -> [String: Bool] {
        return permissionsStatus()
    }
}
