import Foundation

/// Represents the precision level of headband fit quality (HSI_PRECISION).
/// Based on libmuse SDK documentation: 1 = good, 2 = mediocre, 4 = poor.
public enum HsiPrecision: String, CaseIterable {
    /// Value 1: Good headband fit
    case GOOD = "GOOD"
    /// Value 2: Mediocre headband fit
    case MEDIOCRE = "MEDIOCRE"
    /// Value 4: Poor headband fit
    case POOR = "POOR"
    /// Any other value: Unknown/unrecognized fit quality
    case UNKNOWN = "UNKNOWN"
}

/// Extension to convert Int values from HSI_PRECISION packets to HsiPrecision enum.
/// Maps: 1 → GOOD, 2 → MEDIOCRE, 4 → POOR, others → UNKNOWN
/// 
/// - Parameter intValue: The Int value from HSI_PRECISION packet
/// - Returns: The corresponding HsiPrecision enum value
public func hsiPrecisionFromInt(_ intValue: Int) -> HsiPrecision {
    switch intValue {
    case 1:
        return .GOOD
    case 2:
        return .MEDIOCRE
    case 4:
        return .POOR
    default:
        return .UNKNOWN
    }
}
