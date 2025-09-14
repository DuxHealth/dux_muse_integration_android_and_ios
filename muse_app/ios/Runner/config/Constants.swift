import Foundation

/// Object containing all constants used throughout the Muse iOS app.
/// Centralizes string constants, error codes, event types, and configuration values.
struct Constants {
    
    /// Flutter platform channel names for communication.
    struct Channels {
        /// Method channel name for Flutter-native method calls
        static let METHODS = "muse_methods"
        /// Event channel name for Flutter-native event streaming
        static let EVENTS = "muse_events"
    }
    
    /// Method names for Flutter platform channel calls.
    struct Methods {
        static let INITIALIZE_SDK = "initializeSDK"
        static let START_DEVICE_SCAN = "startDeviceScan"
        static let STOP_DEVICE_SCAN = "stopDeviceScan"
        static let CONNECT_DEVICE = "connectDevice"
        static let DISCONNECT_DEVICE = "disconnectDevice"
        static let START_DATA_STREAM = "startDataStream"
        static let STOP_DATA_STREAM = "stopDataStream"
        // Per-signal controls
        static let START_EEG = "startEeg"
        static let STOP_EEG = "stopEeg"
        static let START_PPG = "startPpg"
        static let STOP_PPG = "stopPpg"
        static let START_FNIR = "startFnir"
        static let STOP_FNIR = "stopFnir"
        // Quality measurement controls
        static let START_EEG_QUALITY = "startEegQuality"
        static let STOP_EEG_QUALITY = "stopEegQuality"
        static let START_PPG_QUALITY = "startPpgQuality"
        static let STOP_PPG_QUALITY = "stopPpgQuality"
        static let START_FNIR_QUALITY = "startFnirQuality"
        static let STOP_FNIR_QUALITY = "stopFnirQuality"
        static let START_ARTIFACTS = "startArtifacts"
        static let STOP_ARTIFACTS = "stopArtifacts"
        // EEG-derived data controls
        static let START_HSI_PRECISION = "startHsiPrecision"
        static let STOP_HSI_PRECISION = "stopHsiPrecision"
        static let START_BAND_POWERS = "startBandPowers"
        static let STOP_BAND_POWERS = "stopBandPowers"
        static let START_EEG_DERIVED = "startEegDerived"
        static let STOP_EEG_DERIVED = "stopEegDerived"
        // QUANTIZATION
        static let START_QUANTIZATION = "startQuantization"
        static let STOP_QUANTIZATION = "stopQuantization"
        // Device information
        static let GET_DEVICE_INFO = "getDeviceInfo"
        static let GET_ALL_DEVICE_INFO = "getAllDeviceInfo"
        // Preset management
        static let GET_CURRENT_PRESET = "getCurrentPreset"
        static let SET_PRESET = "setPreset"
    }
    
    /// Operation names for error reporting and logging.
    struct Operations {
        static let START_DATA_STREAMING = "startDataStreaming"
        static let STOP_DATA_STREAMING = "stopDataStreaming"
        static let CONNECT_TO_DEVICE = "connectToDevice"
        static let DISCONNECT_FROM_DEVICE = "disconnectFromDevice"
        // Error operation constants
        static let SCAN_OPERATION = "scan"
        static let CONNECT_OPERATION = "connect"
        static let DISCOVERY_OPERATION = "discovery"
        static let DEVICE_OPERATION = "device"
        static let UNKNOWN_OPERATION = "unknown"
    }
    
    /// Event type names for Flutter event channel communication.
    struct EventTypes {
        static let DEVICE_DISCOVERY = "deviceDiscovery"
        static let SCAN_STATUS = "scanStatus"
        static let PERMISSION_STATUS = "permissionStatus"
        static let CONNECTION_STATUS = "connectionStatus"
        static let CONNECTION_ERROR = "connectionError"
        static let DISCOVERY_ERROR = "discoveryError"
        static let SCAN_ERROR = "scanError"
        static let DEVICE_ERROR = "deviceError"
        static let DATA_PACKET = "dataPacket"
    }
    
    /// Scan status values for device scanning operations.
    struct ScanStatus {
        static let STARTED = "started"
        static let STOPPED = "stopped"
    }
    
    /// Device connection state values.
    struct ConnectionStates {
        /// Device is disconnected
        static let DISCONNECTED = "DISCONNECTED"
    }
    
    /// Connection-related configuration values.
    struct Connection {
        /// Connection timeout in milliseconds
        static let TIMEOUT_MS: Int64 = 10000
        /// Reconnection delay in milliseconds
        static let RECONNECT_DELAY_MS: Int64 = 1000
    }
    
    /// Listener type identifiers for Muse SDK listeners.
    struct ListenerTypes {
        /// Connection listener type
        static let CONNECTION = "connection"
        /// Error listener type
        static let ERROR = "error"
    }
    
    /// Status values for various operations and states.
    struct Status {
        /// Permissions are required but not yet granted
        static let PERMISSIONS_REQUIRED = "permissions_required"
        /// Operation or permission granted
        static let GRANTED = "granted"
        /// Operation or permission denied
        static let DENIED = "denied"
    }
    
    /// Error codes for various failure scenarios in the Muse app.
    struct ErrorCodes {
        static let SDK_NOT_INITIALIZED = "SDK_NOT_INITIALIZED"
        static let ALREADY_SCANNING = "ALREADY_SCANNING"
        static let NOT_SCANNING = "NOT_SCANNING"
        static let INVALID_ARGUMENT = "INVALID_ARGUMENT"
        static let DEVICE_NOT_FOUND = "DEVICE_NOT_FOUND"
        static let ALREADY_CONNECTED = "ALREADY_CONNECTED"
        static let NO_DEVICES = "NO_DEVICES"
        static let DEVICE_NOT_CONNECTED = "DEVICE_NOT_CONNECTED"
        static let STREAMING_ERROR = "STREAMING_ERROR"
        static let PERMISSION_DENIED = "PERMISSION_DENIED"
        static let DEVICE_VALIDATION_FAILED = "DEVICE_VALIDATION_FAILED"
        static let CONNECTION_ERROR = "CONNECTION_ERROR"
        static let SDK_INIT_ERROR = "SDK_INIT_ERROR"
        static let SCAN_START_ERROR = "SCAN_START_ERROR"
        static let SCAN_STOP_ERROR = "SCAN_STOP_ERROR"
        static let DEVICE_INFO_ERROR = "DEVICE_INFO_ERROR"
        // Additional error codes for comprehensive error handling
        static let BLUETOOTH_OFF = "BLUETOOTH_OFF"
        static let SCAN_FAILURE = "SCAN_FAILURE"
        static let CONNECT_TIMEOUT = "CONNECT_TIMEOUT"
        static let CONNECT_FAILURE = "CONNECT_FAILURE"
        static let DISCONNECT_FAILURE = "DISCONNECT_FAILURE"
        static let DEVICE_ERROR_GENERIC = "DEVICE_ERROR_GENERIC"
        // Quality measurement error codes
        static let QUALITY_START_ERROR = "QUALITY_START_ERROR"
        static let QUALITY_STOP_ERROR = "QUALITY_STOP_ERROR"
    }
    
    /// Canonical error payload structure for all error events.
    /// Shape: { code: String, message: String, operation: String, deviceId?: String, details?: String, timestamp: Long }
    struct ErrorPayload {
        static let CODE = "code"
        static let MESSAGE = "message"
        static let OPERATION = "operation"
        static let DEVICE_ID = "deviceId"
        static let DETAILS = "details"
        static let TIMESTAMP = "timestamp"
    }
    
    /// Default values used throughout the app when actual values are not available.
    struct Defaults {
        /// Default value for unknown or unavailable data
        static let UNKNOWN = "Unknown"
        /// Default RSSI value for device signal strength
        static let DEFAULT_RSSI = -50
        /// Default sampling frequency in Hz for EEG data
        static let DEFAULT_SAMPLING_FREQUENCY = 256.0
    }
    
    /// Permission-related constants for runtime permission handling.
    struct Permissions {
        /// Array of required permissions for Muse device operations
        static let REQUIRED = [
            "bluetooth-peripheral",
            "bluetooth-central"
        ]
        /// Request code for permission requests
        static let REQUEST_CODE = 1001
    }
}