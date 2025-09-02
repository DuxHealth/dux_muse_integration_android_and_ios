package com.example.muse_app.config

import com.choosemuse.libmuse.MusePreset

/**
 * Configuration for Muse device presets and their signal capabilities.
 * Based on Muse SDK documentation for different device models.
 */
object PresetsConfig {
    
    /**
     * Information about a Muse preset including its signal capabilities.
     */
    data class PresetInfo(
        val preset: MusePreset,
        val name: String,
        val description: String,
        val supportsEeg: Boolean,
        val supportsPpg: Boolean,
        val supportsOptics: Boolean,
        val supportsThermistor: Boolean
    )
    
    /**
     * Get all available presets for a specific device model.
     * @param model The device model (e.g., "MU_05", "MS_03")
     * @return List of PresetInfo objects for the model, empty list if model is null
     */
    fun getPresetsForModel(model: String?): List<PresetInfo> {
        if (model == null) {
            android.util.Log.e("PresetsConfig", "getPresetsForModel called with null model parameter")
            return emptyList()
        }
        
        return when (model.uppercase()) {
            "MU_05" -> getMu05Presets()
            "MS_03" -> getMs03Presets()
            else -> getDefaultPresets()
        }
    }
    
    /**
     * Get preset information by preset name.
     * @param name The preset name
     * @return PresetInfo object or null if not found or if name is null
     */
    fun getPresetInfoByName(name: String?): PresetInfo? {
        if (name == null) {
            android.util.Log.e("PresetsConfig", "getPresetInfoByName called with null name parameter")
            return null
        }
        
        return allPresets.find { it.name == name }
    }
    
    private fun getMu05Presets(): List<PresetInfo> {
        return listOf(
            // EEG-only presets (no PPG/FNIR) (20, 21, 22, 23, 54)
            PresetInfo(
                preset = MusePreset.PRESET_20,
                name = "PRESET_20",
                description = "5 CH EEG, 12 bit @ 256 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF.",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_21,
                name = "PRESET_21",
                description = "4 CH EEG, 12 bit @ 256 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF.",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_22,
                name = "PRESET_22",
                description = "4 CH EEG, 12 bit @ 256 Hz, 0.1 Hz battery, 32 Hz DRL/REF.",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_23,
                name = "PRESET_23",
                description = "5 CH EEG, 12 bit @ 256 Hz, 0.1 Hz battery, 32 Hz DRL/REF.",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_54,
                name = "PRESET_54",
                description = "6 CH EEG, 12 bit @ 128 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 16 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            // PPG-enabled presets (50, 51, 52, 53, 55, 60, 61, 63)
            PresetInfo(
                preset = MusePreset.PRESET_50,
                name = "PRESET_50",
                description = "5 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_51,
                name = "PRESET_51",
                description = "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_52,
                name = "PRESET_52",
                description = "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 0.1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_53,
                name = "PRESET_53",
                description = "6 CH EEG, 12 bit @ 256 Hz, 32 Hz DRL/REF, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_55,
                name = "PRESET_55",
                description = "4 CH EEG, 12 bit @ 128 Hz, PPG @ 64 Hz, 0.1 Hz battery, 16 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_60,
                name = "PRESET_60",
                description = "5 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_61,
                name = "PRESET_61",
                description = "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_63,
                name = "PRESET_63",
                description = "6 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            )
        )
    }
    
    private fun getMs03Presets(): List<PresetInfo> {
        return listOf(
            // EEG-only (no PPG/FNIR) presets (1021, 1022)
            PresetInfo(
                preset = MusePreset.PRESET_1021,
                name = "PRESET_1021",
                description = "4 CH EEG, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1022,
                name = "PRESET_1022",
                description = "8 CH EEG, 14 bit @ 256 Hz, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            // Optics-enabled presets (1025-102A, 1031-1036, 1041-1046)
            PresetInfo(
                preset = MusePreset.PRESET_1025,
                name = "PRESET_1025",
                description = "16 CH Optics @ 64 Hz, low power",
                supportsEeg = false,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1026,
                name = "PRESET_1026",
                description = "16 CH Optics @ 64 Hz, high power",
                supportsEeg = false,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1027,
                name = "PRESET_1027",
                description = "8 CH Optics @ 64 Hz, low power",
                supportsEeg = false,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1028,
                name = "PRESET_1028",
                description = "8 CH Optics @ 64 Hz, high power",
                supportsEeg = false,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1029,
                name = "PRESET_1029",
                description = "4 CH Optics @ 64 Hz, low power",
                supportsEeg = false,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_102A,
                name = "PRESET_102A",
                description = "4 CH Optics @ 64 Hz, high power",
                supportsEeg = false,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1031,
                name = "PRESET_1031",
                description = "4 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1032,
                name = "PRESET_1032",
                description = "4 CH EEG, 16 CH Optics @ 64 Hz, high power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1033,
                name = "PRESET_1033",
                description = "4 CH EEG, 8 CH Optics @ 64 Hz, low power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1034,
                name = "PRESET_1034",
                description = "4 CH EEG, 8 CH Optics @ 64 Hz, high power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1035,
                name = "PRESET_1035",
                description = "4 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1036,
                name = "PRESET_1036",
                description = "4 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1041,
                name = "PRESET_1041",
                description = "8 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1042,
                name = "PRESET_1042",
                description = "8 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1043,
                name = "PRESET_1043",
                description = "8 CH EEG, 14 bit @ 256 Hz, 8 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1044,
                name = "PRESET_1044",
                description = "8 CH EEG, 14 bit @ 256 Hz, 8 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1045,
                name = "PRESET_1045",
                description = "8 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1046,
                name = "PRESET_1046",
                description = "8 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            // Non-EEG/PPG/FNIR presets 
            PresetInfo(
                preset = MusePreset.PRESET_1023,
                name = "PRESET_1023",
                description = "Battery only @ 5 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1024,
                name = "PRESET_1024",
                description = "52 Hz accelerometer/gyro",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            )
        )
    }
    
    private fun getDefaultPresets(): List<PresetInfo> {
        // Return basic EEG presets for unknown models
        return listOf(
            PresetInfo(
                preset = MusePreset.PRESET_20,
                name = "PRESET_20",
                description = "4 EEG @ 64 Hz (Default)",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_21,
                name = "PRESET_21",
                description = "4 EEG @ 256 Hz (Default)",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            )
        )
    }
    
    // All available presets for reference
    private val allPresets: List<PresetInfo> by lazy {
        getMu05Presets() + getMs03Presets() + getDefaultPresets()
    }

    /**
     * Extract sampling frequency from preset description
     * @param presetName The preset name to extract frequency from
     * @return Sampling frequency in Hz or null if not found
     */
    fun getSamplingFrequency(presetName: String?): Double? {
        if (presetName == null) return null
        
        val presetInfo = getPresetInfoByName(presetName)
        return presetInfo?.let { preset ->
            extractFrequencyFromDescription(preset.description)
        }
    }

    /**
     * Extract sampling frequency from preset description string
     * @param description Preset description (e.g., "4 EEG @ 256 Hz")
     * @return Sampling frequency in Hz or null if not found
     */
    private fun extractFrequencyFromDescription(description: String): Double? {
        return try {
            // Pattern: "4 EEG @ 256 Hz" -> extract "256"
            val frequencyPattern = Regex("""@\s*(\d+)\s*Hz""")
            val matchResult = frequencyPattern.find(description)
            matchResult?.groupValues?.get(1)?.toDouble()
        } catch (e: Exception) {
            null
        }
    }
}
