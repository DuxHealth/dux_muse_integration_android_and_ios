/// Configuration object for Muse device presets and their signal capabilities.
/// Provides predefined configurations for different Muse device models.
/// Based on Muse SDK documentation for different device models.
///
/// This module serves as the single source of truth for preset configurations,
/// replacing the need to query native Android/iOS code for preset metadata.
import '../models/preset_option.dart';

class PresetsConfig {
  /// Information about a Muse preset including its signal capabilities.
  /// Contains the preset configuration and available signal types for a specific Muse device model.
  ///
  /// @property name Human-readable name of the preset
  /// @property description Detailed description of the preset capabilities
  /// @property supportsEeg Whether this preset supports EEG signals
  /// @property supportsPpg Whether this preset supports PPG signals
  /// @property supportsOptics Whether this preset supports optics/fNIRS signals
  /// @property supportsThermistor Whether this preset supports thermistor data
  static const Map<String, PresetOption> _allPresetsMap = {
    "PRESET_20": PresetOption(
      name: "PRESET_20",
      description:
          "5 CH EEG, 12 bit @ 256 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF.",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_21": PresetOption(
      name: "PRESET_21",
      description:
          "4 CH EEG, 12 bit @ 256 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF.",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_22": PresetOption(
      name: "PRESET_22",
      description: "4 CH EEG, 12 bit @ 256 Hz, 0.1 Hz battery, 32 Hz DRL/REF.",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_23": PresetOption(
      name: "PRESET_23",
      description: "5 CH EEG, 12 bit @ 256 Hz, 0.1 Hz battery, 32 Hz DRL/REF.",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_54": PresetOption(
      name: "PRESET_54",
      description:
          "6 CH EEG, 12 bit @ 128 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 16 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    // PPG-enabled presets (50, 51, 52, 53, 55, 60, 61, 63)
    "PRESET_50": PresetOption(
      name: "PRESET_50",
      description:
          "5 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_51": PresetOption(
      name: "PRESET_51",
      description:
          "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_52": PresetOption(
      name: "PRESET_52",
      description:
          "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 0.1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_53": PresetOption(
      name: "PRESET_53",
      description:
          "6 CH EEG, 12 bit @ 256 Hz, 32 Hz DRL/REF, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_55": PresetOption(
      name: "PRESET_55",
      description:
          "4 CH EEG, 12 bit @ 128 Hz, PPG @ 64 Hz, 0.1 Hz battery, 16 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_60": PresetOption(
      name: "PRESET_60",
      description:
          "5 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_61": PresetOption(
      name: "PRESET_61",
      description:
          "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_63": PresetOption(
      name: "PRESET_63",
      description:
          "6 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF, THERMISTOR @ 16 Hz",
      supportsEeg: true,
      supportsPpg: true,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    //// MS Devices ////
    ////////////////////
    "PRESET_1021": PresetOption(
      name: "PRESET_1021",
      description:
          "4 CH EEG, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_1022": PresetOption(
      name: "PRESET_1022",
      description: "8 CH EEG, 14 bit @ 256 Hz, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    // Optics-enabled presets (1025-102A, 1031-1036, 1041-1046)
    "PRESET_1025": PresetOption(
      name: "PRESET_1025",
      description: "16 CH Optics @ 64 Hz, low power",
      supportsEeg: false,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1026": PresetOption(
      name: "PRESET_1026",
      description: "16 CH Optics @ 64 Hz, high power",
      supportsEeg: false,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1027": PresetOption(
      name: "PRESET_1027",
      description: "8 CH Optics @ 64 Hz, low power",
      supportsEeg: false,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1028": PresetOption(
      name: "PRESET_1028",
      description: "8 CH Optics @ 64 Hz, high power",
      supportsEeg: false,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1029": PresetOption(
      name: "PRESET_1029",
      description: "4 CH Optics @ 64 Hz, low power",
      supportsEeg: false,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_102A": PresetOption(
      name: "PRESET_102A",
      description: "4 CH Optics @ 64 Hz, high power",
      supportsEeg: false,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1031": PresetOption(
      name: "PRESET_1031",
      description:
          "4 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1032": PresetOption(
      name: "PRESET_1032",
      description:
          "4 CH EEG, 16 CH Optics @ 64 Hz, high power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1033": PresetOption(
      name: "PRESET_1033",
      description:
          "4 CH EEG, 8 CH Optics @ 64 Hz, low power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1034": PresetOption(
      name: "PRESET_1034",
      description:
          "4 CH EEG, 8 CH Optics @ 64 Hz, high power, 14 bit @ 256 Hz, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1035": PresetOption(
      name: "PRESET_1035",
      description:
          "4 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1036": PresetOption(
      name: "PRESET_1036",
      description:
          "4 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1041": PresetOption(
      name: "PRESET_1041",
      description:
          "8 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1042": PresetOption(
      name: "PRESET_1042",
      description:
          "8 CH EEG, 14 bit @ 256 Hz, 16 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1043": PresetOption(
      name: "PRESET_1043",
      description:
          "8 CH EEG, 14 bit @ 256 Hz, 8 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1044": PresetOption(
      name: "PRESET_1044",
      description:
          "8 CH EEG, 14 bit @ 256 Hz, 8 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1045": PresetOption(
      name: "PRESET_1045",
      description:
          "8 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, low power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    "PRESET_1046": PresetOption(
      name: "PRESET_1046",
      description:
          "8 CH EEG, 14 bit @ 256 Hz, 4 CH Optics @ 64 Hz, high power, 52 Hz accelerometer/gyro, 1 Hz battery, 32 Hz DRL/REF",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: true,
      supportsThermistor: false,
    ),
    // Non-EEG/PPG/FNIR presets
    "PRESET_1023": PresetOption(
      name: "PRESET_1023",
      description: "Battery only @ 5 Hz",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
    "PRESET_1024": PresetOption(
      name: "PRESET_1024",
      description: "52 Hz accelerometer/gyro",
      supportsEeg: true,
      supportsPpg: false,
      supportsOptics: false,
      supportsThermistor: false,
    ),
  };

  /// Map of model names to their supported preset names.
  /// Maps device model identifiers to lists of compatible preset names.
  static const Map<String, List<String>> _modelPresetNames = {
    "MU_03": [
      "PRESET_20",
      "PRESET_21",
      "PRESET_22",
      "PRESET_23",
      "PRESET_50",
      "PRESET_51",
      "PRESET_52",
    ],
    "MU_05": [
      "PRESET_20",
      "PRESET_21",
      "PRESET_22",
      "PRESET_23",
      "PRESET_54",
      "PRESET_50",
      "PRESET_51",
      "PRESET_52",
      "PRESET_53",
      "PRESET_55",
      "PRESET_60",
      "PRESET_61",
      "PRESET_63",
    ],
    "MU_06": [
      "PRESET_20",
      "PRESET_21",
      "PRESET_22",
      "PRESET_23",
      "PRESET_50",
      "PRESET_51",
      "PRESET_52",
      "PRESET_53",
    ],
    "MS_03": [
      "PRESET_1021",
      "PRESET_1022",
      "PRESET_1025",
      "PRESET_1026",
      "PRESET_1027",
      "PRESET_1028",
      "PRESET_1029",
      "PRESET_102A",
      "PRESET_1031",
      "PRESET_1032",
      "PRESET_1033",
      "PRESET_1034",
      "PRESET_1035",
      "PRESET_1036",
      "PRESET_1041",
      "PRESET_1042",
      "PRESET_1043",
      "PRESET_1044",
      "PRESET_1045",
      "PRESET_1046",
      "PRESET_1023",
      "PRESET_1024",
    ],
  };

  /// Gets default preset names for unknown models.
  /// Returns a fallback list of presets when the device model is not recognized.
  ///
  /// @return List of default preset names
  static List<String> _getDefaultPresetNames() {
    return ["PRESET_20", "PRESET_21"];
  }

  /// Gets all available presets for a specific device model.
  /// Returns a list of PresetOption objects that are compatible with the specified device model.
  ///
  /// @param model The device model (e.g., "MU_05", "MU_06", "MS_03")
  /// @return List of PresetOption objects for the model, empty list if model is null
  static List<PresetOption> getPresetsForModel(String? model) {
    if (model == null) {
      return [];
    }

    final presetNames =
        _modelPresetNames[model.toUpperCase()] ?? _getDefaultPresetNames();
    return presetNames
        .map((presetName) => _allPresetsMap[presetName]!)
        .whereType<PresetOption>()
        .toList();
  }

  /// Gets preset information by preset name.
  /// Returns detailed information about a specific preset configuration.
  ///
  /// @param name The preset name
  /// @return PresetOption object or null if not found or if name is null
  static PresetOption? getPresetInfo(String? name) {
    if (name == null) {
      return null;
    }

    return _allPresetsMap[name];
  }

  /// Extracts sampling frequency from preset description.
  /// Parses the preset description to find the sampling frequency in Hz.
  ///
  /// @param presetName The preset name to extract frequency from
  /// @return Sampling frequency in Hz or null if not found
  static double? getSamplingFrequency(String? presetName) {
    if (presetName == null) return null;

    final presetInfo = getPresetInfo(presetName);
    if (presetInfo == null) return null;

    return _extractFrequencyFromDescription(presetInfo.description);
  }

  /// Extracts sampling frequency from preset description string.
  /// Uses regex pattern matching to find frequency values in the description.
  ///
  /// @param description Preset description (e.g., "4 EEG @ 256 Hz")
  /// @return Sampling frequency in Hz or null if not found
  static double? _extractFrequencyFromDescription(String description) {
    try {
      // Pattern: "4 EEG @ 256 Hz" -> extract "256"
      final frequencyPattern = RegExp(r'@\s*(\d+)\s*Hz');
      final matchResult = frequencyPattern.firstMatch(description);
      final frequencyString = matchResult?.group(1);
      return frequencyString != null ? double.parse(frequencyString) : null;
    } catch (e) {
      return null;
    }
  }
}
