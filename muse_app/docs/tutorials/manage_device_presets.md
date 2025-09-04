# Managing Muse Device Presets

This tutorial explains how to manage Muse device presets across all levels of our repository, from native code to Dart API. Understanding presets is crucial for controlling which signals are available for data collection.

## What are Muse Device Presets?

Muse device presets are predefined configurations that determine which signals can be acquired from a Muse headband and at what sampling rates. Each preset specifies:

- **Signal Types**: Which signals are available (EEG, PPG, fNIR/optics, thermistor)
- **Sampling Rates**: The frequency at which each signal is sampled
- **Bit Depth**: The resolution of the data (10-bit, 12-bit, 14-bit)
- **Additional Data**: Accelerometer, gyroscope, battery, DRL/REF data availability
- **Power Settings**: Low power vs high power modes for optics

### Key Preset Categories

1. **EEG-Only Presets** (e.g., PRESET_20, PRESET_21): Basic EEG acquisition
2. **EEG + PPG Presets** (e.g., PRESET_50, PRESET_51): EEG with photoplethysmography
3. **EEG + fNIR Presets** (e.g., PRESET_1031, PRESET_1032): EEG with functional near-infrared spectroscopy
4. **fNIR-Only Presets** (e.g., PRESET_1025, PRESET_1026): Pure optics measurements
5. **Specialized Presets** (e.g., PRESET_1023, PRESET_1024): Battery monitoring, accelerometer only

### Device Model Compatibility

Different Muse device models support different presets as defined in `PresetsConfig`:

- **MU_03** (Muse 2 2018): `["PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23", "PRESET_50", "PRESET_51", "PRESET_52"]`
- **MU_05** (Muse 2): `["PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23", "PRESET_54", "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53", "PRESET_55", "PRESET_60", "PRESET_61", "PRESET_63"]`
- **MU_06** (Muse 2 2024): `["PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23", "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53"]`
- **MS_03** (Muse S): `["PRESET_1021", "PRESET_1022", "PRESET_1025", "PRESET_1026", "PRESET_1027", "PRESET_1028", "PRESET_1029", "PRESET_102A", "PRESET_1031", "PRESET_1032", "PRESET_1033", "PRESET_1034", "PRESET_1035", "PRESET_1036", "PRESET_1041", "PRESET_1042", "PRESET_1043", "PRESET_1044", "PRESET_1045", "PRESET_1046", "PRESET_1023", "PRESET_1024"]`

## Architecture Overview

The preset management system spans multiple layers:

```
┌─────────────────────────────────────────────────────────────┐
│                    Dart UI Layer                            │
├─────────────────────────────────────────────────────────────┤
│                 Dart Controller Layer                       │
│              (MuseController, DeviceSignalState)            │
├─────────────────────────────────────────────────────────────┤
│                  Dart Service Layer                         │
│              (PresetManager, MusePlatformChannel)           │
├─────────────────────────────────────────────────────────────┤
│                  Dart Config Layer                          │
│              (PresetsConfig - single source of truth)       │
├─────────────────────────────────────────────────────────────┤
│                 Platform Bridge Layer                       │
│              (FlutterBridge, MainActivity)                  │
├─────────────────────────────────────────────────────────────┤
│                  Native Service Layer                       │
│              (MuseService - getCurrentPreset, setPreset)    │
├─────────────────────────────────────────────────────────────┤
│                   Muse SDK Layer                            │
│              (MusePreset enum, setPreset())                 │
└─────────────────────────────────────────────────────────────┘
```

## Implementation Details

### 1. Native Code Layer

#### Android Implementation

**File**: `android/app/src/main/kotlin/com/example/muse_app/muse/MuseService.kt`

The service layer that interfaces with the Muse SDK for preset operations:

```kotlin
/**
 * Get current preset for a device.
 * Retrieves the currently active preset configuration from the device.
 */
fun getCurrentPreset(deviceId: String?): String?

/**
 * Set preset for a device.
 * Applies a specific preset configuration to the device based on preset name.
 */
fun setPreset(deviceId: String?, presetName: String?): Boolean
```

**Note**: Preset metadata (available presets, signal support, descriptions) is managed in Dart via `PresetsConfig`, not in native Android code.

#### iOS Implementation

**File**: `ios/Muse.framework/Headers/api/IXNMusePreset.h`

The iOS SDK defines presets as an enum:

```objc
typedef NS_ENUM(NSInteger, IXNMusePreset) {
    IXNMusePresetPreset10,    // 4 CH EEG, 10 bit @ 220 Hz
    IXNMusePresetPreset20,    // 5 CH EEG, 12 bit @ 256 Hz
    IXNMusePresetPreset21,    // 4 CH EEG, 12 bit @ 256 Hz (default)
    // ... many more presets
};
```

### 2. Platform Bridge Layer

**File**: `android/app/src/main/kotlin/com/example/muse_app/bridge/FlutterBridge.kt`

Handles method channel calls from Dart:

```kotlin
Constants.Methods.GET_CURRENT_PRESET -> {
    val deviceId = call.argument<String>("deviceId")
    callbacks.getCurrentPreset(deviceId, result)
}
Constants.Methods.SET_PRESET -> {
    val deviceId = call.argument<String>("deviceId")
    val presetName = call.argument<String>("presetName")
    callbacks.setPreset(deviceId, presetName, result)
}
```

**File**: `android/app/src/main/kotlin/com/example/muse_app/MainActivity.kt`

Implements the callback methods:

```kotlin
override fun getCurrentPreset(deviceId: String?, result: MethodChannel.Result) {
    val currentPreset = museService.getCurrentPreset(deviceId)
    result.success(currentPreset)
}

override fun setPreset(deviceId: String?, presetName: String?, result: MethodChannel.Result) {
    val success = museService.setPreset(deviceId, presetName)
    result.success(success)
}
```

### 3. Dart Service Layer

**File**: `lib/services/preset_manager.dart`

The primary service for managing Muse device presets, delegating to PresetsConfig for metadata and MusePlatformChannel for native operations:

```dart
class PresetManager {
  final MusePlatformChannel _channel;

  /// Get supported presets for a specific device model.
  /// Uses the Dart config to return preset information without native calls.
  List<PresetOption> getSupportedPresets(String deviceId, String model) {
    return PresetsConfig.getPresetsForModel(model);
  }

  /// Get current preset for a specific device.
  /// Calls the native platform to get the currently configured preset.
  Future<String?> getCurrentPreset(String deviceId) async {
    return await _channel.getCurrentPreset(deviceId);
  }

  /// Set preset for a specific device.
  /// Calls the native platform to set the device preset.
  Future<bool> setPreset(String deviceId, String presetName) async {
    return await _channel.setPreset(deviceId, presetName);
  }

  /// Get preset information by name.
  PresetOption? getPresetInfo(String presetName) {
    return PresetsConfig.getPresetInfo(presetName);
  }
}
```

**File**: `lib/services/muse_platform_channel.dart`

Provides the low-level Dart interface to native preset operations:

```dart
/// Get current preset for a device.
Future<String?> getCurrentPreset(String deviceId) async {
  final dynamic result = await _methodChannel.invokeMethod('getCurrentPreset', {'deviceId': deviceId});
  return result is String ? result : null;
}

/// Set preset for a device
Future<bool> setPreset(String deviceId, String presetName) async {
  final bool result = await _methodChannel.invokeMethod('setPreset', {
    'deviceId': deviceId,
    'presetName': presetName,
  });
  return result;
}
```

### 4. Dart Config Layer

**File**: `lib/config/presets_config.dart`

The single source of truth for preset configurations and device model compatibility:

```dart
class PresetsConfig {
  /// Gets all available presets for a specific device model.
  static List<PresetOption> getPresetsForModel(String? model) {
    if (model == null) return [];
    
    final presetNames = _modelPresetNames[model.toUpperCase()] ?? _getDefaultPresetNames();
    return presetNames.map((presetName) => _allPresetsMap[presetName]!).whereType<PresetOption>().toList();
  }

  /// Gets preset information by preset name.
  static PresetOption? getPresetInfo(String? name) {
    if (name == null) return null;
    return _allPresetsMap[name];
  }

  /// Extracts sampling frequency from preset description.
  static double? getSamplingFrequency(String? presetName) {
    if (presetName == null) return null;
    
    final presetInfo = getPresetInfo(presetName);
    if (presetInfo == null) return null;
    
    return _extractFrequencyFromDescription(presetInfo.description);
  }
}
```

**File**: `lib/models/preset_option.dart`

The Dart model representing preset information:

```dart
class PresetOption {
  final String name;
  final String description;
  final bool supportsEeg;
  final bool supportsPpg;
  final bool supportsOptics;
  final bool supportsThermistor;

  factory PresetOption.fromMap(Map<String, dynamic> map) {
    return PresetOption(
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      supportsEeg: map['supportsEeg'] as bool? ?? false,
      supportsPpg: map['supportsPpg'] as bool? ?? false,
      supportsOptics: map['supportsOptics'] as bool? ?? false,
      supportsThermistor: map['supportsThermistor'] as bool? ?? false,
    );
  }
}
```

### 5. Dart Controller Layer

**File**: `lib/controllers/muse_controller.dart`

High-level preset management with state tracking, delegating to PresetManager:

```dart
/// Get supported presets for a specific device.
Future<List<PresetOption>> getSupportedPresets(String deviceId) async {
  try {
    final device = _devices.firstWhere((d) => d.id == deviceId, orElse: () => throw StateError('Device not found'));
    return _presetManager.getSupportedPresets(deviceId, device.model ?? 'UNKNOWN');
  } catch (e) {
    _log.error('Failed to fetch supported presets for device $deviceId: $e');
    return [];
  }
}

/// Set preset for a specific device
Future<bool> setPreset(String deviceId, String presetName) async {
  final state = _deviceSignals[deviceId];
  if (state == null) return false;
  
  try {
    // Set applying preset state
    state.isApplyingPreset = true;
    _signalsController.add(Map.from(_deviceSignals));
    
    final success = await _presetManager.setPreset(deviceId, presetName);
    
    if (success) {
      // Update device signal state
      state.currentPreset = presetName;
      // Update signal support based on new preset
      final preset = _presetManager.getPresetInfo(presetName) ?? PresetOption.fromMap({});
      state.updateSignalSupport(preset);
      
      // Automatically stop unsupported signals
      await _stopUnsupportedSignals(deviceId, preset);
    }
    
    return success;
  } finally {
    state.isApplyingPreset = false;
    _signalsController.add(Map.from(_deviceSignals));
  }
}

/// Fetch and update preset information for a device.
Future<void> fetchPresetInfo(String deviceId) async {
  final state = _deviceSignals[deviceId];
  if (state == null) return;
  
  try {
    // Fetch available presets and current preset in parallel
    final device = _devices.firstWhere((d) => d.id == deviceId, orElse: () => throw StateError('Device not found'));
    final results = await Future.wait([
      Future.value(_presetManager.getSupportedPresets(deviceId, device.model ?? 'UNKNOWN')),
      _presetManager.getCurrentPreset(deviceId),
    ]);
    
    state.availablePresets = results[0] as List<PresetOption>;
    state.currentPreset = results[1] as String?;
    state.updateSignalSupport(state.availablePresets.firstWhere(
      (preset) => preset.name == state.currentPreset,
      orElse: () => PresetOption.fromMap({}),
    ));
    
    _signalsController.add(Map.from(_deviceSignals));
  } catch (e) {
    _log.error('Failed to fetch preset info for device $deviceId: $e');
  }
}
```

**File**: `lib/models/device_signal_state.dart`

Tracks preset state and signal support:

```dart
class DeviceSignalState {
  // Preset Management State
  List<PresetOption> availablePresets = [];
  String? currentPreset;
  bool isApplyingPreset = false;
  
  // Signal Support Tracking
  bool supportsEeg = true;
  bool supportsPpg = false;
  bool supportsOptics = false;
  bool supportsThermistor = false;
  
  /// Update signal support based on the current preset
  void updateSignalSupport(PresetOption? preset) {
    if (preset == null) {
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
  
  /// Check if a specific signal type is supported
  bool isSignalSupported(String signalType) {
    switch (signalType.toLowerCase()) {
      case 'eeg': return supportsEeg;
      case 'ppg': return supportsPpg;
      case 'fnir':
      case 'optics': return supportsOptics;
      case 'thermistor': return supportsThermistor;
      default: return false;
    }
  }
}
```

## How Presets Affect Data Collection

### Signal Availability

Presets directly control which signals can be acquired:

```dart
// Check if a signal can be started
bool canStartSignal(String deviceId, String signalType) {
  final state = _deviceSignals[deviceId];
  return state?.isSignalSupported(signalType) ?? false;
}
```

### Automatic Signal Management

When a preset is changed, the system automatically:

1. **Stops Unsupported Signals**: Any active signals not supported by the new preset are automatically stopped
2. **Updates UI State**: The UI is notified of signal support changes
3. **Validates Operations**: Future signal start requests are validated against the current preset

### Data Quality and Sampling Rates

Different presets provide different data characteristics:

- **EEG Sampling**: 128 Hz, 256 Hz, or 220 Hz depending on preset
- **PPG Sampling**: 64 Hz when available
- **fNIR Sampling**: 64 Hz when available
- **Bit Depth**: 10-bit, 12-bit, or 14-bit resolution
- **Power Modes**: Low power vs high power for optics measurements

## Usage Examples

### Getting Available Presets

```dart
// Get all presets supported by a device (based on device model via PresetsConfig)
final presets = await museController.getSupportedPresets(deviceId);
for (final preset in presets) {
  print('${preset.name}: ${preset.description}');
  print('  EEG: ${preset.supportsEeg}');
  print('  PPG: ${preset.supportsPpg}');
  print('  fNIR: ${preset.supportsOptics}');
}
```

### Setting a Preset

```dart
// Set a specific preset
final success = await museController.setPreset(deviceId, 'PRESET_50');
if (success) {
  print('Preset set successfully');
} else {
  print('Failed to set preset');
}
```

### Checking Signal Support

```dart
// Check if EEG can be started
if (museController.canStartSignal(deviceId, 'eeg')) {
  await museController.startEeg(deviceId);
} else {
  print('EEG not supported by current preset');
}
```

### Monitoring Preset Changes

```dart
// Listen to device signal state changes
museController.signalsStream.listen((deviceSignals) {
  for (final entry in deviceSignals.entries) {
    final deviceId = entry.key;
    final state = entry.value;
    
    if (state.isApplyingPreset) {
      print('Applying preset to $deviceId...');
    } else if (state.currentPreset != null) {
      print('Current preset for $deviceId: ${state.currentPreset}');
      print('EEG supported: ${state.supportsEeg}');
      print('PPG supported: ${state.supportsPpg}');
      print('fNIR supported: ${state.supportsOptics}');
    }
  }
});
```

## Best Practices

### 1. Preset Selection Strategy

- **For EEG-only applications**: Use PRESET_20 or PRESET_21
- **For EEG + heart rate**: Use PRESET_50 or PRESET_51
- **For EEG + brain oxygenation**: Use PRESET_1031 or PRESET_1032
- **For pure fNIR measurements**: Use PRESET_1025 or PRESET_1026

### 2. Error Handling

Always handle preset operations gracefully:

```dart
try {
  final success = await museController.setPreset(deviceId, presetName);
  if (!success) {
    // Handle preset setting failure
    showError('Failed to set preset $presetName');
  }
} catch (e) {
  // Handle exceptions
  showError('Error setting preset: $e');
}
```

### 3. State Validation

Always validate signal support before starting signals:

```dart
if (!museController.canStartSignal(deviceId, 'ppg')) {
  showWarning('PPG not supported by current preset');
  return;
}
```

### 4. User Feedback

Provide clear feedback during preset changes:

```dart
// Show loading state
setState(() {
  isApplyingPreset = true;
});

final success = await museController.setPreset(deviceId, presetName);

setState(() {
  isApplyingPreset = false;
  if (success) {
    showSuccess('Preset applied successfully');
  } else {
    showError('Failed to apply preset');
  }
});
```

## Troubleshooting

### Common Issues

1. **Preset Not Found**: Ensure the preset name matches exactly (case-sensitive)
2. **Device Disconnection**: Setting a preset may cause temporary disconnection
3. **Signal Loss**: Unsupported signals are automatically stopped when preset changes
4. **Model Mismatch**: Some presets are only available on specific device models

### Debug Information

Enable logging to troubleshoot preset issues:

```dart
// Check current preset
final currentPreset = await museController.getCurrentPreset(deviceId);
print('Current preset: $currentPreset');

// Check available presets (sourced from PresetsConfig based on device model)
final presets = await museController.getSupportedPresets(deviceId);
print('Available presets: ${presets.map((p) => p.name).toList()}');
```

**Note**: Supported preset list is sourced from Dart `PresetsConfig`. If you modify `lib/config/presets_config.dart`, rebuild/restart the app to apply updates.

## Conclusion

Muse device presets are fundamental to controlling data acquisition capabilities. Understanding how they work across all layers of the application enables proper signal management and ensures optimal data collection for your specific use case. Always validate signal support before starting data streams and handle preset changes gracefully to provide a smooth user experience.
