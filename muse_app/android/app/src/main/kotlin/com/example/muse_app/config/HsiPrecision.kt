package com.example.muse_app.config

/**
 * Represents the precision level of headband fit quality (HSI_PRECISION).
 * Based on libmuse SDK documentation: 1 = good, 2 = mediocre, 4 = poor.
 */
enum class HsiPrecision {
    GOOD,       // Value 1: Good headband fit
    MEDIOCRE,   // Value 2: Mediocre headband fit  
    POOR,       // Value 4: Poor headband fit
    UNKNOWN     // Any other value: Unknown/unrecognized fit quality
}

/**
 * Extension function to convert Double values from HSI_PRECISION packets to HsiPrecision enum.
 * Maps: 1 → GOOD, 2 → MEDIOCRE, 4 → POOR, others → UNKNOWN
 */
fun Double.toHsiPrecision(): HsiPrecision = when (this.toInt()) {
    1 -> HsiPrecision.GOOD
    2 -> HsiPrecision.MEDIOCRE
    4 -> HsiPrecision.POOR
    else -> HsiPrecision.UNKNOWN
}
