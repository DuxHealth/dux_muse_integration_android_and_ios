package com.example.muse_app.config

/**
 * Represents the precision level of headband fit quality (HSI_PRECISION).
 * Based on libmuse SDK documentation: 1 = good, 2 = mediocre, 4 = poor.
 */
enum class HsiPrecision {
    /** Value 1: Good headband fit */
    GOOD,
    /** Value 2: Mediocre headband fit */
    MEDIOCRE,
    /** Value 4: Poor headband fit */
    POOR,
    /** Any other value: Unknown/unrecognized fit quality */
    UNKNOWN
}

/**
 * Extension function to convert Double values from HSI_PRECISION packets to HsiPrecision enum.
 * Maps: 1 → GOOD, 2 → MEDIOCRE, 4 → POOR, others → UNKNOWN
 * 
 * @receiver The Double value from HSI_PRECISION packet
 * @return The corresponding HsiPrecision enum value
 */
fun Double.toHsiPrecision(): HsiPrecision = when (this.toInt()) {
    1 -> HsiPrecision.GOOD
    2 -> HsiPrecision.MEDIOCRE
    4 -> HsiPrecision.POOR
    else -> HsiPrecision.UNKNOWN
}
