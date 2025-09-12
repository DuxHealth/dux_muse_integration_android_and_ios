import Foundation

/// Maps SDK objects/enums to Dart-compatible maps (model names, presets, etc.)
class DeviceInfoMapper {
    
    /// Maps IXNMuse to DeviceInfo
    static func mapToDeviceInfo(from muse: IXNMuse, isConnected: Bool = false) -> DeviceInfo {
        let rawDeviceId = muse.getMacAddress() ?? "unknown"
        let deviceId = convertUuidToMacAddress(rawDeviceId)
        
        let model: String
        if isConnected {
            // After connection, we can get the correct model
            model = convertMuseModelToString(muse.getModel())
        } else {
            // During discovery, try to get model but fallback to "Unknown" like Android
            do {
                model = convertMuseModelToString(muse.getModel())
            } catch {
                model = "Unknown"
            }
        }
        
        return DeviceInfo(
            id: deviceId,
            name: muse.getName() ?? "Muse Device",
            address: deviceId, // Use same as ID for parity
            isConnected: isConnected,
            connectionState: isConnected ? "CONNECTED" : "DISCONNECTED",
            rssi: muse.getRssi(),
            model: model,
            firmwareVersion: "unknown", // Not available in iOS SDK
            batteryLevel: 0, // Will be updated when connected
            lastSeen: Int64(Date().timeIntervalSince1970 * 1000),
            isPaired: false
        )
    }
    
    /// Converts UUID from SDK to MAC address format
    private static func convertUuidToMacAddress(_ uuid: String) -> String {
        // Remove hyphens and convert to MAC format
        let cleanUuid = uuid.replacingOccurrences(of: "-", with: "")
        let macAddress = String(cleanUuid.prefix(12))
        
        // Format as MAC address (XX:XX:XX:XX:XX:XX)
        var formatted = ""
        for (index, char) in macAddress.enumerated() {
            if index > 0 && index % 2 == 0 {
                formatted += ":"
            }
            formatted += String(char)
        }
        
        return formatted.uppercased()
    }
    
    /// Converts IXNMuseModel enum to string
    private static func convertMuseModelToString(_ model: IXNMuseModel) -> String {
        switch model.rawValue {
        case 0: return "MU_01" // IXNMuseModelMu01
        case 1: return "MU_02" // IXNMuseModelMu02
        case 2: return "MU_03" // IXNMuseModelMu03
        case 3: return "MU_04" // IXNMuseModelMu04
        case 4: return "MU_05" // IXNMuseModelMu05
        case 5: return "MU_06" // IXNMuseModelMu06
        case 6: return "MS_03" // IXNMuseModelMs03
        default: return "Unknown"
        }
    }
    
    /// Maps preset enum to string
    static func presetToString(_ preset: IXNMusePreset) -> String {
        switch preset {
        case IXNMusePreset.preset10: return "PRESET_10"
        case IXNMusePreset.preset12: return "PRESET_12"
        case IXNMusePreset.preset14: return "PRESET_14"
        case IXNMusePreset.preset20: return "PRESET_20"
        case IXNMusePreset.preset21: return "PRESET_21"
        case IXNMusePreset.preset22: return "PRESET_22"
        case IXNMusePreset.preset23: return "PRESET_23"
        case IXNMusePreset.presetAb: return "PRESET_AB"
        case IXNMusePreset.presetAd: return "PRESET_AD"
        case IXNMusePreset.preset31: return "PRESET_31"
        case IXNMusePreset.preset32: return "PRESET_32"
        case IXNMusePreset.preset50: return "PRESET_50"
        case IXNMusePreset.preset51: return "PRESET_51"
        case IXNMusePreset.preset52: return "PRESET_52"
        case IXNMusePreset.preset53: return "PRESET_53"
        case IXNMusePreset.preset54: return "PRESET_54"
        case IXNMusePreset.preset55: return "PRESET_55"
        case IXNMusePreset.preset60: return "PRESET_60"
        case IXNMusePreset.preset61: return "PRESET_61"
        case IXNMusePreset.preset63: return "PRESET_63"
        default: return "UNKNOWN"
        }
    }
    
    /// Maps string to preset enum
    static func stringToPreset(_ presetString: String) -> IXNMusePreset? {
        switch presetString {
        case "PRESET_10": return IXNMusePreset.preset10
        case "PRESET_12": return IXNMusePreset.preset12
        case "PRESET_14": return IXNMusePreset.preset14
        case "PRESET_20": return IXNMusePreset.preset20
        case "PRESET_21": return IXNMusePreset.preset21
        case "PRESET_22": return IXNMusePreset.preset22
        case "PRESET_23": return IXNMusePreset.preset23
        case "PRESET_AB": return IXNMusePreset.presetAb
        case "PRESET_AD": return IXNMusePreset.presetAd
        case "PRESET_31": return IXNMusePreset.preset31
        case "PRESET_32": return IXNMusePreset.preset32
        case "PRESET_50": return IXNMusePreset.preset50
        case "PRESET_51": return IXNMusePreset.preset51
        case "PRESET_52": return IXNMusePreset.preset52
        case "PRESET_53": return IXNMusePreset.preset53
        case "PRESET_54": return IXNMusePreset.preset54
        case "PRESET_55": return IXNMusePreset.preset55
        case "PRESET_60": return IXNMusePreset.preset60
        case "PRESET_61": return IXNMusePreset.preset61
        case "PRESET_63": return IXNMusePreset.preset63
        default: return nil
        }
    }
}
