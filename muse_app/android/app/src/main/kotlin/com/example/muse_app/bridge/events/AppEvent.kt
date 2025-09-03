package com.example.muse_app.bridge.events

/**
 * Sealed interface representing all possible events that can be emitted from the native side to Flutter.
 * Provides type-safe event handling with structured data for different event types.
 */
sealed interface AppEvent {
    /**
     * Event representing the current permission status.
     * 
     * @property allGranted Whether all required permissions are granted
     * @property permissions Map of permission names to their grant status
     */
    data class PermissionStatus(
        val allGranted: Boolean,
        val permissions: Map<String, Boolean>
    ) : AppEvent

    /**
     * Event representing the status of device scanning operations.
     * 
     * @property status The scan status (e.g., "started", "stopped")
     * @property message Human-readable message describing the status
     * @property timestamp Timestamp when the event occurred
     */
    data class ScanStatus(
        val status: String,
        val message: String,
        val timestamp: Long = System.currentTimeMillis()
    ) : AppEvent

    /**
     * Event representing the discovery of available Muse devices.
     * 
     * @property devices List of discovered device information maps
     * @property totalCount Total number of devices discovered
     * @property scanActive Whether device scanning is currently active
     * @property timestamp Timestamp when the discovery event occurred
     */
    data class DeviceDiscovery(
        val devices: List<Map<String, Any>>,
        val totalCount: Int,
        val scanActive: Boolean,
        val timestamp: Long = System.currentTimeMillis()
    ) : AppEvent

    /**
     * Event representing the connection status change of a Muse device.
     * 
     * @property deviceInfo Map containing device information and connection state
     */
    data class ConnectionStatus(
        val deviceInfo: Map<String, Any>
    ) : AppEvent

    /**
     * Event representing an error that occurred during Muse operations.
     * 
     * @property type The type of error event
     * @property error The error message
     * @property details Optional additional error details
     * @property deviceId Optional device ID associated with the error
     */
    data class Error(
        val type: String,
        val error: String,
        val details: String? = null,
        val deviceId: String? = null
    ) : AppEvent

    /**
     * Event representing a data packet received from a Muse device.
     * 
     * @property deviceId The ID of the device that sent the data
     * @property type The type of data packet (e.g., "EEG", "PPG", "OPTICS")
     * @property payload The data payload containing the actual sensor data
     * @property timestamp Timestamp when the data packet was received
     */
    data class DataPacket(
        val deviceId: String,
        val type: String,
        val payload: Map<String, Any>,
        val timestamp: Long = System.currentTimeMillis()
    ) : AppEvent
}


