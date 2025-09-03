package com.example.muse_app.config

import android.Manifest

/**
 * Object containing all constants used throughout the Muse Android app.
 * Centralizes string constants, error codes, event types, and configuration values.
 */
object Constants {
    /**
     * Flutter platform channel names for communication.
     */
    object Channels {
        /** Method channel name for Flutter-native method calls */
        const val METHODS = "muse_methods"
        /** Event channel name for Flutter-native event streaming */
        const val EVENTS = "muse_events"
    }

    /**
     * Method names for Flutter platform channel calls.
     */
    object Methods {
        const val INITIALIZE_SDK = "initializeSDK"
        const val START_DEVICE_SCAN = "startDeviceScan"
        const val STOP_DEVICE_SCAN = "stopDeviceScan"
        const val CONNECT_DEVICE = "connectDevice"
        const val DISCONNECT_DEVICE = "disconnectDevice"
        const val START_DATA_STREAM = "startDataStream"
        const val STOP_DATA_STREAM = "stopDataStream"
        // Per-signal controls
        const val START_EEG = "startEeg"
        const val STOP_EEG = "stopEeg"
        const val START_PPG = "startPpg"
        const val STOP_PPG = "stopPpg"
        const val START_FNIR = "startFnir"
        const val STOP_FNIR = "stopFnir"
        // Quality measurement controls
        const val START_EEG_QUALITY = "startEegQuality"
        const val STOP_EEG_QUALITY = "stopEegQuality"
        const val START_PPG_QUALITY = "startPpgQuality"
        const val STOP_PPG_QUALITY = "stopPpgQuality"
        const val START_FNIR_QUALITY = "startFnirQuality"
        const val STOP_FNIR_QUALITY = "stopFnirQuality"
        const val START_ARTIFACTS = "startArtifacts"
        const val STOP_ARTIFACTS = "stopArtifacts"
        // EEG-derived data controls
        const val START_HSI_PRECISION = "startHsiPrecision"
        const val STOP_HSI_PRECISION = "stopHsiPrecision"
        const val START_BAND_POWERS = "startBandPowers"
        const val STOP_BAND_POWERS = "stopBandPowers"
        const val START_EEG_DERIVED = "startEegDerived"
        const val STOP_EEG_DERIVED = "stopEegDerived"
        // QUANTIZATION
        const val START_QUANTIZATION = "startQuantization"
        const val STOP_QUANTIZATION = "stopQuantization"
        // Device information
        const val GET_DEVICE_INFO = "getDeviceInfo"
        const val GET_ALL_DEVICE_INFO = "getAllDeviceInfo"
        // Preset management
        const val GET_SUPPORTED_PRESETS = "getSupportedPresets"
        const val GET_CURRENT_PRESET = "getCurrentPreset"
        const val SET_PRESET = "setPreset"
    }

    /**
     * Operation names for error reporting and logging.
     */
    object Operations {
        const val START_DATA_STREAMING = "startDataStreaming"
        const val STOP_DATA_STREAMING = "stopDataStreaming"
        const val CONNECT_TO_DEVICE = "connectToDevice"
        const val DISCONNECT_FROM_DEVICE = "disconnectFromDevice"
        // Error operation constants
        const val SCAN_OPERATION = "scan"
        const val CONNECT_OPERATION = "connect"
        const val DISCOVERY_OPERATION = "discovery"
        const val DEVICE_OPERATION = "device"
        const val UNKNOWN_OPERATION = "unknown"
    }

    /**
     * Event type names for Flutter event channel communication.
     */
    object EventTypes {
        const val DEVICE_DISCOVERY = "deviceDiscovery"
        const val SCAN_STATUS = "scanStatus"
        const val PERMISSION_STATUS = "permissionStatus"
        const val CONNECTION_STATUS = "connectionStatus"
        const val CONNECTION_ERROR = "connectionError"
        const val DISCOVERY_ERROR = "discoveryError"
        const val SCAN_ERROR = "scanError"
        const val DEVICE_ERROR = "deviceError"
        const val DATA_PACKET = "dataPacket"
    }

    /**
     * Scan status values for device scanning operations.
     */
    object ScanStatus {
        const val STARTED = "started"
        const val STOPPED = "stopped"
    }

    /**
     * Device connection state values.
     */
    object ConnectionStates {
        /** Device is disconnected */
        const val DISCONNECTED = "DISCONNECTED"
    }

    /**
     * Connection-related configuration values.
     */
    object Connection {
        /** Connection timeout in milliseconds */
        const val TIMEOUT_MS = 10000
        /** Reconnection delay in milliseconds */
        const val RECONNECT_DELAY_MS = 1000
    }

    /**
     * Listener type identifiers for Muse SDK listeners.
     */
    object ListenerTypes {
        /** Connection listener type */
        const val CONNECTION = "connection"
        /** Error listener type */
        const val ERROR = "error"
    }

    /**
     * Status values for various operations and states.
     */
    object Status {
        /** Permissions are required but not yet granted */
        const val PERMISSIONS_REQUIRED = "permissions_required"
        /** Operation or permission granted */
        const val GRANTED = "granted"
        /** Operation or permission denied */
        const val DENIED = "denied"
    }

    /**
     * Error codes for various failure scenarios in the Muse app.
     */
    object ErrorCodes {
        const val SDK_NOT_INITIALIZED = "SDK_NOT_INITIALIZED"
        const val ALREADY_SCANNING = "ALREADY_SCANNING"
        const val NOT_SCANNING = "NOT_SCANNING"
        const val INVALID_ARGUMENT = "INVALID_ARGUMENT"
        const val DEVICE_NOT_FOUND = "DEVICE_NOT_FOUND"
        const val ALREADY_CONNECTED = "ALREADY_CONNECTED"
        const val NO_DEVICES = "NO_DEVICES"
        const val DEVICE_NOT_CONNECTED = "DEVICE_NOT_CONNECTED"
        const val STREAMING_ERROR = "STREAMING_ERROR"
        const val PERMISSION_DENIED = "PERMISSION_DENIED"
        const val DEVICE_VALIDATION_FAILED = "DEVICE_VALIDATION_FAILED"
        const val CONNECTION_ERROR = "CONNECTION_ERROR"
        const val SDK_INIT_ERROR = "SDK_INIT_ERROR"
        const val SCAN_START_ERROR = "SCAN_START_ERROR"
        const val SCAN_STOP_ERROR = "SCAN_STOP_ERROR"
        const val DEVICE_INFO_ERROR = "DEVICE_INFO_ERROR"
        // Additional error codes for comprehensive error handling
        const val BLUETOOTH_OFF = "BLUETOOTH_OFF"
        const val SCAN_FAILURE = "SCAN_FAILURE"
        const val CONNECT_TIMEOUT = "CONNECT_TIMEOUT"
        const val CONNECT_FAILURE = "CONNECT_FAILURE"
        const val DISCONNECT_FAILURE = "DISCONNECT_FAILURE"
        const val DEVICE_ERROR_GENERIC = "DEVICE_ERROR_GENERIC"
        // Quality measurement error codes
        const val QUALITY_START_ERROR = "QUALITY_START_ERROR"
        const val QUALITY_STOP_ERROR = "QUALITY_STOP_ERROR"
    }

    /**
     * Canonical error payload structure for all error events.
     * Shape: { code: String, message: String, operation: String, deviceId?: String, details?: String, timestamp: Long }
     */
    object ErrorPayload {
        const val CODE = "code"
        const val MESSAGE = "message"
        const val OPERATION = "operation"
        const val DEVICE_ID = "deviceId"
        const val DETAILS = "details"
        const val TIMESTAMP = "timestamp"
    }

    /**
     * Default values used throughout the app when actual values are not available.
     */
    object Defaults {
        /** Default value for unknown or unavailable data */
        const val UNKNOWN = "Unknown"
        /** Default RSSI value for device signal strength */
        const val DEFAULT_RSSI = -50
        /** Default sampling frequency in Hz for EEG data */
        const val DEFAULT_SAMPLING_FREQUENCY = 256.0
    }

    /**
     * Permission-related constants for runtime permission handling.
     */
    object Permissions {
        /** Array of required permissions for Muse device operations */
        val REQUIRED = arrayOf(
            Manifest.permission.BLUETOOTH_SCAN,
            Manifest.permission.BLUETOOTH_CONNECT,
            Manifest.permission.ACCESS_FINE_LOCATION
        )
        /** Request code for permission requests */
        const val REQUEST_CODE = 1001
    }
}