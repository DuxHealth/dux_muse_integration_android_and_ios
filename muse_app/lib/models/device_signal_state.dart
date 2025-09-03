/// Model representing the signal state and capabilities for a Muse device.
/// 
/// This model provides comprehensive state management for a single Muse device,
/// tracking all aspects of signal acquisition, quality measurement, and device
/// configuration. It maintains stream subscriptions, packet counters, and preset
/// information to provide real-time status updates to the UI layer.
/// 
/// The model automatically manages signal support based on the current preset
/// configuration and provides validation methods to ensure only supported
/// signals can be started.

import 'dart:async';
import 'preset_option.dart';

/// Represents the signal state and capabilities for a specific Muse device.
/// 
/// This class tracks:
/// - Active signal types (EEG, PPG, fNIR) and their packet counts
/// - Quality measurement states and counts
/// - EEG-derived data states and counts
/// - Stream subscriptions for data reception
/// - Preset configuration and signal support capabilities
/// - Data transmission status
class DeviceSignalState {
  /// Creates a new device signal state for the specified device.
  DeviceSignalState({required this.deviceId});
  
  /// The unique identifier of the device this state represents.
  final String deviceId;
  
  // === Signal Activity State ===
  /// Whether EEG signal acquisition is currently active.
  bool isEegActive = false;
  
  /// Whether PPG signal acquisition is currently active.
  bool isPpgActive = false;
  
  /// Whether fNIR (optics) signal acquisition is currently active.
  bool isFnirActive = false;
  
  /// Whether data transmission is enabled for this device.
  bool dataTxEnabled = false;
  
  // === Packet Counters ===
  /// Number of EEG packets received.
  int eegCount = 0;
  
  /// Number of PPG packets received.
  int ppgCount = 0;
  
  /// Number of fNIR packets received.
  int fnirCount = 0;
  
  // === Stream Subscriptions ===
  /// EEG data stream subscription.
  StreamSubscription<Map<String, dynamic>>? eegSub;
  
  /// PPG data stream subscription.
  StreamSubscription<Map<String, dynamic>>? ppgSub;
  
  /// fNIR data stream subscription.
  StreamSubscription<Map<String, dynamic>>? fnirSub;
  
  // === Quality Measurement State ===
  /// Whether EEG quality measurement is active.
  bool isEegQualityActive = false;
  
  /// Whether PPG quality measurement is active.
  bool isPpgQualityActive = false;
  
  /// Whether fNIR quality measurement is active.
  bool isFnirQualityActive = false;
  
  /// Whether artifacts detection is active.
  bool isArtifactsActive = false;
  
  /// Number of EEG quality packets received.
  int eegQualityCount = 0;
  
  /// Number of PPG quality packets received.
  int ppgQualityCount = 0;
  
  /// Number of heart quality packets received.
  int heartQualityCount = 0;
  
  /// Number of artifacts packets received.
  int artifactsCount = 0;
  
  // === Quality Stream Subscriptions ===
  /// EEG quality stream subscription.
  StreamSubscription<Map<String, dynamic>>? eegQualitySub;
  
  /// PPG quality stream subscription.
  StreamSubscription<Map<String, dynamic>>? ppgQualitySub;
  
  /// Heart quality stream subscription.
  StreamSubscription<Map<String, dynamic>>? heartQualitySub;
  
  /// Artifacts stream subscription.
  StreamSubscription<Map<String, dynamic>>? artifactsSub;
  
  // === EEG-Derived Data State ===
  /// Whether HSI precision measurement is active.
  bool isHsiPrecisionActive = false;
  
  /// Whether band powers measurement is active.
  bool isBandPowersActive = false;
  
  /// Whether other EEG-derived measurements are active.
  bool isEegDerivedActive = false;
  
  /// Whether quantization measurement is active.
  bool isQuantizationActive = false;
  
  /// Number of HSI precision packets received.
  int hsiPrecisionCount = 0;
  
  /// Number of band powers packets received.
  int bandPowersCount = 0;
  
  /// Number of EEG-derived packets received.
  int eegDerivedCount = 0;
  
  /// Number of quantization packets received.
  int quantizationCount = 0;
  
  // === EEG-Derived Stream Subscriptions ===
  /// HSI precision stream subscription.
  StreamSubscription<Map<String, dynamic>>? hsiPrecisionSub;
  
  /// Band powers stream subscription.
  StreamSubscription<Map<String, dynamic>>? bandPowersSub;
  
  /// EEG-derived stream subscription.
  StreamSubscription<Map<String, dynamic>>? eegDerivedSub;
  
  /// Quantization stream subscription.
  StreamSubscription<Map<String, dynamic>>? quantizationSub;
  
  // === Preset Management State ===
  /// Available presets for this device.
  List<PresetOption> availablePresets = [];
  
  /// Currently selected preset name.
  String? currentPreset;
  
  /// Whether a preset is currently being applied.
  bool isApplyingPreset = false;
  
  // === Signal Support Tracking ===
  /// Whether EEG signals are supported by the current preset.
  bool supportsEeg = true;  // Default to true as most presets support EEG
  
  /// Whether PPG signals are supported by the current preset.
  bool supportsPpg = false;
  
  /// Whether optics (fNIR) signals are supported by the current preset.
  bool supportsOptics = false;
  
  /// Whether thermistor signals are supported by the current preset.
  bool supportsThermistor = false;
  
  /// Whether EEG-derived data is supported.
  /// EEG-derived data is always supported when EEG is supported.
  bool get supportsEegDerived => supportsEeg;
  
  /// Update signal support based on the current preset.
  /// 
  /// The [preset] parameter specifies the preset option to base signal support on, or null for defaults.
  void updateSignalSupport(PresetOption? preset) {
    if (preset == null) {
      // Default to basic EEG support if no preset is selected
      supportsEeg = true;
      supportsPpg = false;
      supportsOptics = false;
      supportsThermistor = false;
    } else {
      supportsEeg = preset.supportsEeg;
      supportsPpg = preset.supportsPpg;
      supportsOptics = preset.supportsOptics;
      supportsThermistor = preset.supportsThermistor;
    }
  }
  
  /// Check if a specific signal type is supported by the current preset.
  /// 
  /// [signalType] The signal type to check (e.g., 'eeg', 'ppg', 'optics').
  /// 
  /// Returns true if the signal type is supported, false otherwise.
  bool isSignalSupported(String signalType) {
    switch (signalType.toLowerCase()) {
      case 'eeg':
        return supportsEeg;
      case 'ppg':
        return supportsPpg;
      case 'fnir':
      case 'optics':
        return supportsOptics;
      case 'thermistor':
        return supportsThermistor;
      case 'hsi_precision':
      case 'band_powers':
      case 'eeg_derived':
        return supportsEegDerived;
      case 'quantization':
        return supportsEegDerived; // Quantization is supported when EEG-derived is supported
      default:
        return false;
    }
  }
}
