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
     * @return List of PresetInfo objects for the model
     */
    fun getPresetsForModel(model: String): List<PresetInfo> {
        return when (model.uppercase()) {
            "MU_05" -> getMu05Presets()
            "MS_03" -> getMs03Presets()
            else -> getDefaultPresets()
        }
    }
    
    /**
     * Get preset information by preset name.
     * @param name The preset name
     * @return PresetInfo object or null if not found
     */
    fun getPresetInfoByName(name: String): PresetInfo? {
        return allPresets.find { it.name == name }
    }
    
    private fun getMu05Presets(): List<PresetInfo> {
        return listOf(
            // PPG-enabled presets (50, 51, 52, 53, 55, 60, 61, 63)
            PresetInfo(
                preset = MusePreset.PRESET_50,
                name = "PRESET_50",
                description = "4 EEG + PPG @ 64 Hz",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_51,
                name = "PRESET_51",
                description = "4 EEG + PPG @ 256 Hz",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_52,
                name = "PRESET_52",
                description = "4 EEG + PPG @ 500 Hz",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_53,
                name = "PRESET_53",
                description = "4 EEG + PPG @ 1000 Hz",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_55,
                name = "PRESET_55",
                description = "4 EEG + PPG @ 64 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_60,
                name = "PRESET_60",
                description = "4 EEG + PPG @ 64 Hz + Gyroscope",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_61,
                name = "PRESET_61",
                description = "4 EEG + PPG @ 64 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_63,
                name = "PRESET_63",
                description = "4 EEG + PPG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = false
            ),
            // EEG-only presets (20, 21, 22, 23, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 54, 56, 57, 58, 59, 62, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99)
            PresetInfo(
                preset = MusePreset.PRESET_20,
                name = "PRESET_20",
                description = "4 EEG @ 64 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_21,
                name = "PRESET_21",
                description = "4 EEG @ 256 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_22,
                name = "PRESET_22",
                description = "4 EEG @ 500 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_23,
                name = "PRESET_23",
                description = "4 EEG @ 1000 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_25,
                name = "PRESET_25",
                description = "4 EEG @ 64 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_26,
                name = "PRESET_26",
                description = "4 EEG @ 256 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_27,
                name = "PRESET_27",
                description = "4 EEG @ 500 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_28,
                name = "PRESET_28",
                description = "4 EEG @ 1000 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_29,
                name = "PRESET_29",
                description = "4 EEG @ 64 Hz + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_30,
                name = "PRESET_30",
                description = "4 EEG @ 256 Hz + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_31,
                name = "PRESET_31",
                description = "4 EEG @ 500 Hz + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_32,
                name = "PRESET_32",
                description = "4 EEG @ 1000 Hz + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_33,
                name = "PRESET_33",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_34,
                name = "PRESET_34",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_35,
                name = "PRESET_35",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_36,
                name = "PRESET_36",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_37,
                name = "PRESET_37",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_38,
                name = "PRESET_38",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_39,
                name = "PRESET_39",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_40,
                name = "PRESET_40",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_41,
                name = "PRESET_41",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_42,
                name = "PRESET_42",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_43,
                name = "PRESET_43",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_44,
                name = "PRESET_44",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_45,
                name = "PRESET_45",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_46,
                name = "PRESET_46",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_47,
                name = "PRESET_47",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_48,
                name = "PRESET_48",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_49,
                name = "PRESET_49",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_54,
                name = "PRESET_54",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_56,
                name = "PRESET_56",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_57,
                name = "PRESET_57",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_58,
                name = "PRESET_58",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_59,
                name = "PRESET_59",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_62,
                name = "PRESET_62",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_64,
                name = "PRESET_64",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_65,
                name = "PRESET_65",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_66,
                name = "PRESET_66",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_67,
                name = "PRESET_67",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_68,
                name = "PRESET_68",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_69,
                name = "PRESET_69",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_70,
                name = "PRESET_70",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_71,
                name = "PRESET_71",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_72,
                name = "PRESET_72",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_73,
                name = "PRESET_73",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_74,
                name = "PRESET_74",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_75,
                name = "PRESET_75",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_76,
                name = "PRESET_76",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_77,
                name = "PRESET_77",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_78,
                name = "PRESET_78",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_79,
                name = "PRESET_79",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_80,
                name = "PRESET_80",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_81,
                name = "PRESET_81",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_82,
                name = "PRESET_82",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_83,
                name = "PRESET_83",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_84,
                name = "PRESET_84",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_85,
                name = "PRESET_85",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_86,
                name = "PRESET_86",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_87,
                name = "PRESET_87",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_88,
                name = "PRESET_88",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_89,
                name = "PRESET_89",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_90,
                name = "PRESET_90",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_91,
                name = "PRESET_91",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_92,
                name = "PRESET_92",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_93,
                name = "PRESET_93",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_94,
                name = "PRESET_94",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_95,
                name = "PRESET_95",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_96,
                name = "PRESET_96",
                description = "4 EEG @ 256 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_97,
                name = "PRESET_97",
                description = "4 EEG @ 500 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_98,
                name = "PRESET_98",
                description = "4 EEG @ 1000 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            ),
            PresetInfo(
                preset = MusePreset.PRESET_99,
                name = "PRESET_99",
                description = "4 EEG @ 64 Hz + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer + Gyroscope + DRL/REF + AUX + Temperature + Battery + PPG + Accelerometer",
                supportsEeg = true,
                supportsPpg = true,
                supportsOptics = false,
                supportsThermistor = true
            )
        )
    }
    
    private fun getMs03Presets(): List<PresetInfo> {
        return listOf(
            // Optics-enabled presets (1025-102A, 1031-1036, 1041-1046)
            PresetInfo(
                preset = MusePreset.PRESET_1025,
                name = "PRESET_1025",
                description = "4 EEG + 4 Optics @ 64 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1026,
                name = "PRESET_1026",
                description = "4 EEG + 4 Optics @ 256 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1027,
                name = "PRESET_1027",
                description = "4 EEG + 4 Optics @ 500 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1028,
                name = "PRESET_1028",
                description = "4 EEG + 4 Optics @ 1000 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1029,
                name = "PRESET_1029",
                description = "4 EEG + 4 Optics @ 64 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_102A,
                name = "PRESET_102A",
                description = "4 EEG + 4 Optics @ 256 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1031,
                name = "PRESET_1031",
                description = "4 EEG + 16 Optics @ 64 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1032,
                name = "PRESET_1032",
                description = "4 EEG + 16 Optics @ 256 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1033,
                name = "PRESET_1033",
                description = "4 EEG + 16 Optics @ 500 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1034,
                name = "PRESET_1034",
                description = "4 EEG + 16 Optics @ 1000 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1035,
                name = "PRESET_1035",
                description = "4 EEG + 16 Optics @ 64 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1036,
                name = "PRESET_1036",
                description = "4 EEG + 16 Optics @ 256 Hz + Accelerometer",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1041,
                name = "PRESET_1041",
                description = "4 EEG + 16 Optics @ 64 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1042,
                name = "PRESET_1042",
                description = "4 EEG + 16 Optics @ 256 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1043,
                name = "PRESET_1043",
                description = "4 EEG + 16 Optics @ 500 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1044,
                name = "PRESET_1044",
                description = "4 EEG + 16 Optics @ 1000 Hz + Accelerometer + Gyroscope",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1045,
                name = "PRESET_1045",
                description = "4 EEG + 16 Optics @ 64 Hz + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1046,
                name = "PRESET_1046",
                description = "4 EEG + 16 Optics @ 256 Hz + Accelerometer + Gyroscope + DRL/REF",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = true,
                supportsThermistor = false
            ),
            // EEG-only presets (1021, 1022)
            PresetInfo(
                preset = MusePreset.PRESET_1021,
                name = "PRESET_1021",
                description = "4 EEG @ 64 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1022,
                name = "PRESET_1022",
                description = "4 EEG @ 256 Hz",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            // Special presets (1023, 1024) - per docs these may have specific configurations
            PresetInfo(
                preset = MusePreset.PRESET_1023,
                name = "PRESET_1023",
                description = "4 EEG @ 64 Hz + Special Configuration",
                supportsEeg = true,
                supportsPpg = false,
                supportsOptics = false,
                supportsThermistor = false
            ),
            PresetInfo(
                preset = MusePreset.PRESET_1024,
                name = "PRESET_1024",
                description = "4 EEG @ 256 Hz + Special Configuration",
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
}
