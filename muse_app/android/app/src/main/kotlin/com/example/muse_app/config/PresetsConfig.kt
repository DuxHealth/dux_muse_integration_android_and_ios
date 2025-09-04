package com.example.muse_app.config

import com.choosemuse.libmuse.MusePreset

/**
 * Configuration object for Muse device presets and their signal capabilities.
 * Provides predefined configurations for different Muse device models.
 * Based on Muse SDK documentation for different device models.
 */
object PresetsConfig {
    
    /**
     * Information about a Muse preset including its signal capabilities.
     * Contains the preset configuration and available signal types for a specific Muse device model.
     * 
     * @property preset The MusePreset enum value
     * @property name Human-readable name of the preset
     * @property description Detailed description of the preset capabilities
     * @property supportsEeg Whether this preset supports EEG signals
     * @property supportsPpg Whether this preset supports PPG signals
     * @property supportsOptics Whether this preset supports optics/fNIRS signals
     * @property supportsThermistor Whether this preset supports thermistor data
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
     * Hardcoded map of all available presets by preset name.
     * Contains comprehensive preset configurations for all supported Muse device models.
     * TODO: Fill in all preset entries
     */
    private val allPresetsMap: Map<String, PresetInfo> = mapOf(
        "PRESET_20" to PresetInfo(
            //// MU Devices ////
            ////////////////////
            preset = MusePreset.PRESET_20,
            name = "PRESET_20",
            description = "5 CH EEG, 12 bit @ 256 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF.",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_21" to PresetInfo(
            preset = MusePreset.PRESET_21,
            name = "PRESET_21",
            description = "4 CH EEG, 12 bit @ 256 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF.",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_22" to PresetInfo(
            preset = MusePreset.PRESET_22,
            name = "PRESET_22",
            description = "4 CH EEG, 12 bit @ 256 Hz, 0.1 Hz battery, 32 Hz DRL/REF.",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_23" to PresetInfo(
            preset = MusePreset.PRESET_23,
            name = "PRESET_23",
            description = "5 CH EEG, 12 bit @ 256 Hz, 0.1 Hz battery, 32 Hz DRL/REF.",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_54" to PresetInfo(
            preset = MusePreset.PRESET_54,
            name = "PRESET_54",
            description = "6 CH EEG, 12 bit @ 128 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 16 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        // PPG-enabled presets (50, 51, 52, 53, 55, 60, 61, 63)
        "PRESET_50" to PresetInfo(
            preset = MusePreset.PRESET_50,
            name = "PRESET_50",
            description = "5 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_51" to PresetInfo(
            preset = MusePreset.PRESET_51,
            name = "PRESET_51",
            description = "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_52" to PresetInfo(
            preset = MusePreset.PRESET_52,
            name = "PRESET_52",
            description = "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 0.1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_53" to PresetInfo(
            preset = MusePreset.PRESET_53,
            name = "PRESET_53",
            description = "6 CH EEG, 12 bit @ 256 Hz, 32 Hz DRL/REF, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_55" to PresetInfo(
            preset = MusePreset.PRESET_55,
            name = "PRESET_55",
            description = "4 CH EEG, 12 bit @ 128 Hz, PPG @ 64 Hz, 0.1 Hz battery, 16 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_60" to PresetInfo(
            preset = MusePreset.PRESET_60,
            name = "PRESET_60",
            description = "5 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_61" to PresetInfo(
            preset = MusePreset.PRESET_61,
            name = "PRESET_61",
            description = "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_63" to PresetInfo(
            preset = MusePreset.PRESET_63,
            name = "PRESET_63",
            description = "6 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
            supportsEeg = true,
            supportsPpg = true,
            supportsOptics = false,
            supportsThermistor = false
        ),
        //// MS Devices ////
        ////////////////////
        "PRESET_1021" to PresetInfo(
            preset = MusePreset.PRESET_1021,
            name = "PRESET_1021",
            description = "4 CH EEG, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_1022" to PresetInfo(
            preset = MusePreset.PRESET_1022,
            name = "PRESET_1022",
            description = "8 CH EEG, 14 bit @ 256 Hz, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        // Optics-enabled presets (1025-102A, 1031-1036, 1041-1046)
        "PRESET_1025" to PresetInfo(
            preset = MusePreset.PRESET_1025,
            name = "PRESET_1025",
            description = "16 CH Optics @ 64 Hz, low power",
            supportsEeg = false,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1026" to PresetInfo(
            preset = MusePreset.PRESET_1026,
            name = "PRESET_1026",
            description = "16 CH Optics @ 64 Hz, high power",
            supportsEeg = false,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1027" to PresetInfo(
            preset = MusePreset.PRESET_1027,
            name = "PRESET_1027",
            description = "8 CH Optics @ 64 Hz, low power",
            supportsEeg = false,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1028" to PresetInfo(
            preset = MusePreset.PRESET_1028,
            name = "PRESET_1028",
            description = "8 CH Optics @ 64 Hz, high power",
            supportsEeg = false,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1029" to PresetInfo(
            preset = MusePreset.PRESET_1029,
            name = "PRESET_1029",
            description = "4 CH Optics @ 64 Hz, low power",
            supportsEeg = false,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_102A" to PresetInfo(
            preset = MusePreset.PRESET_102A,
            name = "PRESET_102A",
            description = "4 CH Optics @ 64 Hz, high power",
            supportsEeg = false,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1031" to PresetInfo(
            preset = MusePreset.PRESET_1031,
            name = "PRESET_1031",
            description = "4 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1032" to PresetInfo(
            preset = MusePreset.PRESET_1032,
            name = "PRESET_1032",
            description = "4 CH EEG, 16 CH Optics @ 64 Hz, high power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1033" to PresetInfo(
            preset = MusePreset.PRESET_1033,
            name = "PRESET_1033",
            description = "4 CH EEG, 8 CH Optics @ 64 Hz, low power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1034" to PresetInfo(
            preset = MusePreset.PRESET_1034,
            name = "PRESET_1034",
            description = "4 CH EEG, 8 CH Optics @ 64 Hz, high power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1035" to PresetInfo(
            preset = MusePreset.PRESET_1035,
            name = "PRESET_1035",
            description = "4 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1036" to PresetInfo(
            preset = MusePreset.PRESET_1036,
            name = "PRESET_1036",
            description = "4 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1041" to PresetInfo(
            preset = MusePreset.PRESET_1041,
            name = "PRESET_1041",
            description = "8 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1042" to PresetInfo(
            preset = MusePreset.PRESET_1042,
            name = "PRESET_1042",
            description = "8 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1043" to PresetInfo(
            preset = MusePreset.PRESET_1043,
            name = "PRESET_1043",
            description = "8 CH EEG, 14 bit @ 256 Hz, 8 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1044" to PresetInfo(
            preset = MusePreset.PRESET_1044,
            name = "PRESET_1044",
            description = "8 CH EEG, 14 bit @ 256 Hz, 8 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1045" to PresetInfo(
            preset = MusePreset.PRESET_1045,
            name = "PRESET_1045",
            description = "8 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        "PRESET_1046" to PresetInfo(
            preset = MusePreset.PRESET_1046,
            name = "PRESET_1046",
            description = "8 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = true,
            supportsThermistor = false
        ),
        // Non-EEG/PPG/FNIR presets 
        "PRESET_1023" to PresetInfo(
            preset = MusePreset.PRESET_1023,
            name = "PRESET_1023",
            description = "Battery only @ 5 Hz",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        ),
        "PRESET_1024" to PresetInfo(
            preset = MusePreset.PRESET_1024,
            name = "PRESET_1024",
            description = "52 Hz accelerometer/gyro",
            supportsEeg = true,
            supportsPpg = false,
            supportsOptics = false,
            supportsThermistor = false
        )
    )
    
    /**
     * Map of model names to their supported preset names.
     * Maps device model identifiers to lists of compatible preset names.
     */
    private val modelPresetNames: Map<String, List<String>> = mapOf(
        "MU_03" to listOf(  
            "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23",
            "PRESET_50", "PRESET_51", "PRESET_52"
        ),
        "MU_05" to listOf(
            "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23", "PRESET_54",
            "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53", "PRESET_55",
            "PRESET_60", "PRESET_61", "PRESET_63"
        ),
        "MU_06" to listOf(  
            "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23",
            "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53"
        ),
        "MS_03" to listOf(
            "PRESET_1021", "PRESET_1022", "PRESET_1025", "PRESET_1026", "PRESET_1027",
            "PRESET_1028", "PRESET_1029", "PRESET_102A", "PRESET_1031", "PRESET_1032",
            "PRESET_1033", "PRESET_1034", "PRESET_1035", "PRESET_1036", "PRESET_1041",
            "PRESET_1042", "PRESET_1043", "PRESET_1044", "PRESET_1045", "PRESET_1046",
            "PRESET_1023", "PRESET_1024"
        )
    )
    
    /**
     * Gets default preset names for unknown models.
     * Returns a fallback list of presets when the device model is not recognized.
     * 
     * @return List of default preset names
     */
    private fun getDefaultPresetNames(): List<String> {
        return listOf("PRESET_20", "PRESET_21")
    }
    
    /**
     * Gets all available presets for a specific device model.
     * Returns a list of PresetInfo objects that are compatible with the specified device model.
     * 
     * @param model The device model (e.g., "MU_05", "MU_06", "MS_03")
     * @return List of PresetInfo objects for the model, empty list if model is null
     */
    fun getPresetsForModel(model: String?): List<PresetInfo> {
        if (model == null) {
            android.util.Log.e("PresetsConfig", "getPresetsForModel called with null model parameter")
            return emptyList()
        }
        
        val presetNames = modelPresetNames[model.uppercase()] ?: getDefaultPresetNames()
        return presetNames.mapNotNull { presetName -> allPresetsMap[presetName] }
    }
    
    /**
     * Gets preset information by preset name.
     * Returns detailed information about a specific preset configuration.
     * 
     * @param name The preset name
     * @return PresetInfo object or null if not found or if name is null
     */
    fun getPresetInfoByName(name: String?): PresetInfo? {
        if (name == null) {
            android.util.Log.e("PresetsConfig", "getPresetInfoByName called with null name parameter")
            return null
        }
        
        return allPresetsMap[name]
    }

    /**
     * Extracts sampling frequency from preset description.
     * Parses the preset description to find the sampling frequency in Hz.
     * 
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
     * Extracts sampling frequency from preset description string.
     * Uses regex pattern matching to find frequency values in the description.
     * 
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
