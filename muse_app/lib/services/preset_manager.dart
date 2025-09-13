/// Service for managing Muse device presets.
/// 
/// This service provides a thin interface between the controller and preset operations,
/// delegating to PresetsConfig for metadata and MusePlatformChannel for native operations.
import '../config/presets_config.dart';
import '../models/preset_option.dart';
import 'muse_platform_channel.dart';

class PresetManager {
  /// Creates a new PresetManager with the specified dependencies.
  /// 
  /// The [channel] parameter provides the platform channel for native SDK communication.
  PresetManager({
    required MusePlatformChannel channel,
  }) : _channel = channel;

  final MusePlatformChannel _channel;

  /// Get supported presets for a specific device model.
  /// 
  /// Uses the Dart config to return preset information without native calls.
  /// 
  /// [deviceId] The unique identifier of the device (unused, kept for API consistency).
  /// [model] The device model (e.g., 'MU_03', 'MU_05').
  /// 
  /// Returns a list of supported preset options.
  List<PresetOption> getSupportedPresets(String deviceId, String model) {
    return PresetsConfig.getPresetsForModel(model);
  }

  /// Get current preset for a specific device.
  /// 
  /// Calls the native platform to get the currently configured preset.
  /// 
  /// [deviceId] The unique identifier of the device.
  /// 
  /// Returns the current preset name, or null if not set.
  Future<String?> getCurrentPreset(String deviceId) async {
    return await _channel.getCurrentPreset(deviceId);
  }

  /// Set preset for a specific device.
  /// 
  /// Calls the native platform to set the device preset.
  /// 
  /// [deviceId] The unique identifier of the device.
  /// [presetName] The name of the preset to set.
  /// 
  /// Returns true if successful, false otherwise.
  Future<bool> setPreset(String deviceId, String presetName) async {
    return await _channel.setPreset(deviceId, presetName);
  }

  /// Get preset information by name.
  /// 
  /// Uses the Dart config to return preset metadata.
  /// 
  /// [presetName] The name of the preset.
  /// 
  /// Returns preset information or null if not found.
  PresetOption? getPresetInfo(String presetName) {
    return PresetsConfig.getPresetInfo(presetName);
  }

  /// Get sampling frequency for a preset.
  /// 
  /// Uses the Dart config to extract frequency from preset description.
  /// 
  /// [presetName] The name of the preset.
  /// 
  /// Returns sampling frequency in Hz or null if not found.
  double? getSamplingFrequency(String presetName) {
    return PresetsConfig.getSamplingFrequency(presetName);
  }

  /// Check if a signal can be started for a device based on current preset.
  /// 
  /// Uses the Dart config to validate signal support.
  /// 
  /// [deviceId] The unique identifier of the device (unused, kept for API consistency).
  /// [signalType] The type of signal to check ('eeg', 'ppg', 'optics', etc.).
  /// [currentPreset] The current preset name.
  /// 
  /// Returns true if the signal can be started, false otherwise.
  bool canStartSignal(String deviceId, String signalType, String? currentPreset) {
    if (currentPreset == null) return false;
    
    final presetInfo = getPresetInfo(currentPreset);
    if (presetInfo == null) return false;
    
    switch (signalType.toLowerCase()) {
      case 'eeg':
        return presetInfo.supportsEeg;
      case 'ppg':
        return presetInfo.supportsPpg;
      case 'optics':
      case 'fnir':
        return presetInfo.supportsOptics;
      case 'thermistor':
        return presetInfo.supportsThermistor;
      default:
        return false;
    }
  }
}
