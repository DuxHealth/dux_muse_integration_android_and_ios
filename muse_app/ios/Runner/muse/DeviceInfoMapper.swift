import Foundation

/// Object responsible for mapping Muse device instances to device information maps.
/// Provides utilities for building device information in various formats for Flutter communication.
public class DeviceInfoMapper {
    
    /// Builds basic device information map from a Muse device instance.
    /// 
    /// - Parameters:
    ///   - muse: The Muse device instance to map
    ///   - includeExtendedInfo: Whether to include extended device information
    /// - Returns: Map containing device information
    static func build(_ muse: IXNMuse, includeExtendedInfo: Bool = false) -> [String: Any] {
        let baseInfo: [String: Any] = [
            "id": muse.getMacAddress() ?? "unknown",
            "name": muse.getName() ?? Constants.Defaults.UNKNOWN,
            "address": muse.getMacAddress() ?? "unknown",
            "connectionState": convertConnectionStateToString(muse.getConnectionState()),
            "model": convertModelToString(muse.getModel()),
            "firmwareVersion": Constants.Defaults.UNKNOWN
        ]
        
        if includeExtendedInfo {
            return baseInfo.merging([
                "isConnected": muse.getConnectionState() == .connected,
                "rssi": Constants.Defaults.DEFAULT_RSSI,
                "batteryLevel": Constants.Defaults.UNKNOWN,
                "lastSeen": Int64(Date().timeIntervalSince1970 * 1000),
                "isPaired": false
            ]) { _, new in new }
        } else {
            return baseInfo
        }
    }
    
    /// Builds comprehensive device information with all required fields for the Device Info API.
    /// Includes firmware information, configuration details, and battery level if available.
    /// 
    /// - Parameters:
    ///   - muse: The Muse device instance to map
    ///   - batterySnapshot: Optional battery level snapshot
    /// - Returns: Map containing comprehensive device information
    static func buildComprehensive(_ muse: IXNMuse, batterySnapshot: Double? = nil) -> [String: Any] {
        let model = muse.getModel()
        let family: String
        switch model {
        case .mu02:
            family = "Muse 2"
        case .mu03:
            family = "Muse 2 2018"
        case .mu05:
            family = "Muse 2 2019"
        case .mu06:
            family = "Muse 2 Gen 3"
        default:
            family = Constants.Defaults.UNKNOWN
        }
        
        let eegChannels: [String]
        switch model {
        case .ms03:
            eegChannels = ["EEG1", "EEG2", "EEG3", "EEG4", "AUX1", "AUX2", "AUX3", "AUX4"]
        default:
            eegChannels = ["EEG1", "EEG2", "EEG3", "EEG4", "AUX_LEFT", "AUX_RIGHT"]
        }
        
        let baseInfo: [String: Any] = [
            "deviceId": muse.getMacAddress() ?? "unknown",
            "name": muse.getName() ?? Constants.Defaults.UNKNOWN,
            "model": convertModelToString(model),
            "family": family,
            "connectionState": convertConnectionStateToString(muse.getConnectionState()),
            "eegChannels": eegChannels
        ]
        
        // Add firmware information if available
        var firmwareInfo: [String: Any] = [:]
        do {
            if let version = muse.getVersion() {
                firmwareInfo["firmwareVersion"] = version.getFirmwareVersion() ?? Constants.Defaults.UNKNOWN
                firmwareInfo["firmwareBuild"] = version.getFirmwareBuildNumber() ?? Constants.Defaults.UNKNOWN
                firmwareInfo["firmwareType"] = version.getFirmwareType() ?? Constants.Defaults.UNKNOWN
            }
        } catch {
            // Firmware info not available
        }
        
        // Add configuration information if available
        var configInfo: [String: Any] = [:]
        do {
            if let config = muse.getConfiguration() {
                let serialNumber = config.getSerialNumber()
                if !serialNumber.isEmpty {
                    configInfo["serialNumber"] = serialNumber
                }
                let gain = config.getAfeGain()
                if gain > 0 {
                    configInfo["gain"] = Double(gain)
                }
                
                // Try to get battery percent from configuration first, fallback to snapshot
                let configBattery = config.getBatteryPercentRemaining()
                if configBattery > 0 {
                    configInfo["batteryPercent"] = Double(configBattery)
                } else if let batterySnapshot = batterySnapshot {
                    configInfo["batteryPercent"] = batterySnapshot
                }
            }
        } catch {
            // Configuration not available, try snapshot
            if let batterySnapshot = batterySnapshot {
                configInfo["batteryPercent"] = batterySnapshot
            }
        }
        
        // Add fallback sampling frequency if not found in preset
        if configInfo["samplingFrequencyHz"] == nil {
            configInfo["samplingFrequencyHz"] = Constants.Defaults.DEFAULT_SAMPLING_FREQUENCY
        }
        
        return baseInfo.merging(firmwareInfo) { _, new in new }
            .merging(configInfo) { _, new in new }
    }
    
    /// Converts IXNConnectionState enum to string representation
    /// 
    /// - Parameter state: The connection state enum value
    /// - Returns: String representation of the connection state
    private static func convertConnectionStateToString(_ state: IXNConnectionState) -> String {
        switch state {
        case .connected:
            return "CONNECTED"
        case .connecting:
            return "CONNECTING"
        case .disconnected:
            return "DISCONNECTED"
        case .needsUpdate:
            return "NEEDS_UPDATE"
        @unknown default:
            return "UNKNOWN"
        }
    }
    
    /// Converts IXNMuseModel enum to string representation matching Kotlin format
    /// 
    /// - Parameter model: The Muse model enum value
    /// - Returns: String representation of the model (e.g., "MU_02", "MU_03", "MU_05", "MU_06", "MS_03")
    private static func convertModelToString(_ model: IXNMuseModel) -> String {
        switch model {
        case .mu02:
            return "MU_02"
        case .mu03:
            return "MU_03"
        case .mu05:
            return "MU_05"
        case .mu06:
            return "MU_06"
        case .ms03:
            return "MS_03"
        @unknown default:
            return Constants.Defaults.UNKNOWN
        }
    }
}