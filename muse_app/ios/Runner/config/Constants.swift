import Foundation

/// Application constants mirroring Android Constants.kt
class Constants {
    
    // MARK: - Default Values
    class Defaults {
        static let UNKNOWN = "Unknown"
        static let DEFAULT_DEVICE_NAME = "Muse Device"
        static let DEFAULT_FIRMWARE_VERSION = "unknown"
        static let DEFAULT_BATTERY_LEVEL: Int32 = 0
        static let DEFAULT_RSSI: Int32 = 0
    }
    
    // MARK: - Event Types
    class EventTypes {
        static let DEVICE_DISCOVERY = "deviceDiscovery"
        static let SCAN_STATUS = "scanStatus"
        static let CONNECTION_STATUS = "connectionStatus"
        static let DATA_PACKET = "dataPacket"
        static let CONNECTION_ERROR = "connectionError"
        static let SCAN_ERROR = "scanError"
        static let DISCOVERY_ERROR = "discoveryError"
    }
    
    // MARK: - Connection States
    class ConnectionStates {
        static let CONNECTED = "CONNECTED"
        static let CONNECTING = "CONNECTING"
        static let DISCONNECTED = "DISCONNECTED"
        static let DISCONNECTING = "DISCONNECTING"
    }
    
    // MARK: - Scan Status
    class ScanStatus {
        static let STARTED = "started"
        static let STOPPED = "stopped"
    }
    
    // MARK: - Data Packet Types
    class DataPacketTypes {
        static let EEG = "EEG"
        static let PPG = "PPG"
        static let BATTERY = "BATTERY"
        static let ARTIFACTS = "ARTIFACTS"
        static let OPTICS = "OPTICS"
        static let IS_GOOD = "IS_GOOD"
        static let IS_PPG_GOOD = "IS_PPG_GOOD"
        static let IS_HEART_GOOD = "IS_HEART_GOOD"
    }
    
    // MARK: - Device Models
    class DeviceModels {
        static let MU_01 = "MU_01"
        static let MU_02 = "MU_02"
        static let MU_03 = "MU_03"
        static let MU_04 = "MU_04"
        static let MU_05 = "MU_05"
        static let MU_06 = "MU_06"
        static let MS_03 = "MS_03"
    }
    
    // MARK: - Preset Names
    class PresetNames {
        static let PRESET_10 = "PRESET_10"
        static let PRESET_12 = "PRESET_12"
        static let PRESET_14 = "PRESET_14"
        static let PRESET_20 = "PRESET_20"
        static let PRESET_21 = "PRESET_21"
        static let PRESET_22 = "PRESET_22"
        static let PRESET_23 = "PRESET_23"
        static let PRESET_AB = "PRESET_AB"
        static let PRESET_AD = "PRESET_AD"
        static let PRESET_31 = "PRESET_31"
        static let PRESET_32 = "PRESET_32"
        static let PRESET_50 = "PRESET_50"
        static let PRESET_51 = "PRESET_51"
        static let PRESET_52 = "PRESET_52"
        static let PRESET_53 = "PRESET_53"
        static let PRESET_54 = "PRESET_54"
        static let PRESET_55 = "PRESET_55"
        static let PRESET_60 = "PRESET_60"
        static let PRESET_61 = "PRESET_61"
        static let PRESET_63 = "PRESET_63"
    }
    
    // MARK: - Error Codes
    class ErrorCodes {
        static let CONNECTION_FAILED = "CONNECTION_FAILED"
        static let DISCONNECTION_FAILED = "DISCONNECTION_FAILED"
        static let SCAN_FAILED = "SCAN_FAILED"
        static let DISCOVERY_FAILED = "DISCOVERY_FAILED"
        static let UNKNOWN_ERROR = "UNKNOWN_ERROR"
    }
    
    // MARK: - Timeouts
    class Timeouts {
        static let CONNECTION_TIMEOUT: TimeInterval = 10.0
        static let SCAN_TIMEOUT: TimeInterval = 30.0
        static let RECONNECT_DELAY: TimeInterval = 1.0
    }
}
