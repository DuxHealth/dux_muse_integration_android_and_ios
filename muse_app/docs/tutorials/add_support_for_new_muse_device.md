# Adding Support for New Muse Device Models

This tutorial explains how to add support for new Muse device models in the codebase. When a new Muse device is released, you need to update the preset configuration and potentially add device-specific implementation details to ensure proper signal handling and data collection.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Step 1: Update PresetsConfig.kt](#step-1-update-presetsconfigkt)
4. [Step 2: Add Missing Preset Definitions](#step-2-add-missing-preset-definitions)
5. [Step 3: Device-Specific Configuration](#step-3-device-specific-configuration)
6. [Step 4: Update Documentation](#step-4-update-documentation)
7. [Step 5: Testing](#step-5-testing)
8. [Example: Adding MU_06 Support](#example-adding-mu_06-support)
9. [Best Practices](#best-practices)

## Overview

Adding support for a new Muse device model involves several key steps:

1. **Preset Configuration**: Update `PresetsConfig.kt` to map the device model to its supported presets
2. **Preset Definitions**: Add any missing preset definitions to the `allPresetsMap`
3. **Device-Specific Logic**: Implement any device-specific signal handling requirements
4. **Documentation**: Update relevant documentation and tutorials
5. **Testing**: Verify the implementation works correctly

## Prerequisites

Before adding support for a new device, you need:

- **Muse SDK Documentation**: Access to the official Muse SDK documentation for the new device
- **Device Specifications**: Understanding of the device's capabilities and supported presets
- **Signal Requirements**: Knowledge of how signals are provided (e.g., direct PPG vs derived from optics)

## Step 1: Update PresetsConfig.dart

The first step is to update the `_modelPresetNames` map in `PresetsConfig.dart` to include the new device model and its supported presets.

### Location
`lib/config/presets_config.dart`

**Note**: This Dart configuration serves as the single source of truth for preset metadata. The native code is only used to apply and read the currently active preset, not to define preset capabilities.

### Example: Adding MU_06 Support

```dart
static const Map<String, List<String>> _modelPresetNames = {
  "MU_03": [
    "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23",
    "PRESET_50", "PRESET_51", "PRESET_52"
  ],
  "MU_05": [
    "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23", "PRESET_54",
    "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53", "PRESET_55",
    "PRESET_60", "PRESET_61", "PRESET_63"
  ],
  "MU_06": [  // New device model
    "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23",
    "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53"
  ],
  "MS_03": [
    "PRESET_1021", "PRESET_1022", "PRESET_1025", "PRESET_1026", "PRESET_1027",
    "PRESET_1028", "PRESET_1029", "PRESET_102A", "PRESET_1031", "PRESET_1032",
    "PRESET_1033", "PRESET_1034", "PRESET_1035", "PRESET_1036", "PRESET_1041",
    "PRESET_1042", "PRESET_1043", "PRESET_1044", "PRESET_1045", "PRESET_1046",
    "PRESET_1023", "PRESET_1024"
  ]
};
```

### Key Points

- **Model Name**: Use the exact model identifier from the Muse SDK (e.g., "MU_06", "MS_03")
- **Preset List**: Include all presets supported by the device according to SDK documentation
- **Order**: Maintain consistent ordering (typically EEG-only presets first, then combined presets)

## Step 2: Add Missing Preset Definitions

If the new device supports presets that aren't already defined in `_allPresetsMap`, you need to add them.

### Finding Missing Presets

1. Check the Muse SDK documentation for the new device
2. Compare the device's supported presets with existing `_allPresetsMap` entries
3. Add any missing presets with complete configuration details

### Example: Adding a New Preset

```dart
static const Map<String, PresetOption> _allPresetsMap = {
  // ... existing presets ...
  
  "PRESET_NEW": PresetOption(
    name: "PRESET_NEW",
    description: "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
    supportsEeg: true,
    supportsPpg: true,
    supportsOptics: false,
    supportsThermistor: false,
  ),
};
```

### PresetOption Properties

- **name**: Human-readable preset name
- **description**: Detailed description from SDK documentation
- **supportsEeg**: Whether EEG signals are available
- **supportsPpg**: Whether PPG signals are available
- **supportsOptics**: Whether optics/fNIRS signals are available
- **supportsThermistor**: Whether thermistor data is available

## Step 3: Device-Specific Configuration

Different Muse devices may require specific implementation details for proper signal handling.

### Common Device-Specific Requirements

#### PPG Signal Handling

**MU_05 (Muse 2)**: PPG packets are provided directly by the device
```kotlin
// PPG data comes directly from the device
val ppgData = packet.getPpgChannelValue()
```

**MS_03 (Muse S)**: PPG data is derived from optics data at the application layer
```kotlin
// MS_03 streams both PPG and OPTICS packets
// PPG derivation from optics happens in the app layer, not in native listeners
val ppgData = packet.getPpgChannelValue()  // Still available as PPG packet
val opticsData = packet.getOpticsChannelValue()  // Also available as OPTICS packet
```

**Important**: For PPG quality packets (`IS_PPG_GOOD` and `IS_HEART_GOOD`), use `packet.values()` instead of `getPpgChannelValue()` to avoid crashes:

```kotlin
// IS_PPG_GOOD packet handling
val vals = try { packet.values() } catch (_: Throwable) { arrayListOf<Double>() }
val ambient = if (vals.size > 0) vals[0] else 0.0
val ir =      if (vals.size > 1) vals[1] else 0.0
val red =     if (vals.size > 2) vals[2] else 0.0

// IS_HEART_GOOD packet handling
val vals = try { packet.values() } catch (_: Throwable) { arrayListOf<Double>() }
val isGood = if (vals.isNotEmpty()) (vals[0] != 0.0) else true
```

#### Channel Configuration

Different devices may have different EEG channel configurations:

```kotlin
val eegChannels = when (model) {
    com.choosemuse.libmuse.MuseModel.MS_03 -> 
        listOf("EEG1", "EEG2", "EEG3", "EEG4", "AUX1", "AUX2", "AUX3", "AUX4")
    else -> 
        listOf("EEG1", "EEG2", "EEG3", "EEG4", "AUX_LEFT", "AUX_RIGHT")
}
```

#### Device Family Mapping

Update device family names for proper identification:

```kotlin
val family = when (model) {
    com.choosemuse.libmuse.MuseModel.MU_02 -> "Muse 2"
    com.choosemuse.libmuse.MuseModel.MU_03 -> "Muse 2 2018"
    com.choosemuse.libmuse.MuseModel.MU_06 -> "Muse 2 Gen 3"
    else -> "Unknown"  // Note: MS_03 currently maps to "Unknown"
}
```

### Implementation Locations

- **`lib/config/presets_config.dart`**: Single source of truth for presets and capabilities
- **`lib/services/preset_manager.dart`**: Facade that reads presets from Dart and applies presets via the platform channel
- **`android/app/src/main/kotlin/com/example/muse_app/muse/DeviceInfoMapper.kt`**: Device family and channel configuration
- **`android/app/src/main/kotlin/com/example/muse_app/muse/MuseService.kt`**: Connection, registering data/quality listeners, applying presets
- **`android/app/src/main/kotlin/com/example/muse_app/muse/listeners/DataListenerFactory.kt`**: Packet parsing for EEG/PPG/OPTICS and quality signals

## Step 4: Update Documentation

Update relevant documentation to reflect the new device support.

### Files to Update

1. **Device Presets Tutorial**: `docs/tutorials/manage_device_presets.md`
2. **Signal Type Tutorials**: Update device compatibility sections
3. **README files**: Update device support lists

### Example Documentation Update

```markdown
### Device Model Compatibility

Different Muse device models support different presets:

- **MU_03** (Muse 2 2018): Supports presets 20, 21, 22, 23, 50, 51, 52 (EEG + PPG combinations)
- **MU_05** (Muse 2): Supports presets 20-63 (EEG + PPG combinations)
- **MU_06** (Muse 2 Gen 3): Supports presets 20, 21, 22, 23, 50, 51, 52, 53 (EEG + PPG combinations)
- **MS_03** (Muse S): Supports presets 1021-1046 (EEG + fNIR combinations)
```

## Step 5: Testing

Implement comprehensive testing for the new device support.

### Unit Tests

Create tests to verify preset configuration:

```dart
// test/config/test_presets_config.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/config/presets_config.dart';

void main() {
  group('PresetsConfig', () {
    test('MU_06 model returns correct presets', () {
      final presets = PresetsConfig.getPresetsForModel('MU_06');
      
      expect(presets.length, 8);
      expect(presets.any((p) => p.name == 'PRESET_20'), isTrue);
      expect(presets.any((p) => p.name == 'PRESET_21'), isTrue);
      expect(presets.any((p) => p.name == 'PRESET_22'), isTrue);
      expect(presets.any((p) => p.name == 'PRESET_23'), isTrue);
      expect(presets.any((p) => p.name == 'PRESET_50'), isTrue);
      expect(presets.any((p) => p.name == 'PRESET_51'), isTrue);
      expect(presets.any((p) => p.name == 'PRESET_52'), isTrue);
      expect(presets.any((p) => p.name == 'PRESET_53'), isTrue);
    });
  });
}
```

### Integration Tests

Test the complete flow from device detection to preset application:

```dart
testWidgets('MU_06 device shows correct preset options', (WidgetTester tester) async {
  // Mock MU_06 device connection
  // Verify preset selection UI shows correct options
  // Test preset application
});
```

### Device Testing

If possible, test with actual hardware:

1. Connect the new device model
2. Verify device detection works correctly
3. Test preset selection and application
4. Verify signal data collection works as expected

## Example: Adding MU_06 Support

Here's a complete example of adding support for the MU_06 device model:

### 1. Update PresetsConfig.dart

```dart
static const Map<String, List<String>> _modelPresetNames = {
  // ... existing entries ...
  "MU_06": [
    "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23",
    "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53"
  ],
  // ... rest of entries ...
};
```

### 2. Update DeviceInfoMapper.kt

```kotlin
val family = when (model) {
    com.choosemuse.libmuse.MuseModel.MU_02 -> "Muse 2"
    com.choosemuse.libmuse.MuseModel.MU_03 -> "Muse 2 2018"
    com.choosemuse.libmuse.MuseModel.MU_06 -> "Muse 2 Gen 3"  // Already exists
    else -> "Unknown"
}
```

### 3. Update Documentation

```markdown
- **MU_06** (Muse 2 Gen 3): Supports presets 20, 21, 22, 23, 50, 51, 52, 53 (EEG + PPG combinations)
```

### 4. Add Tests

```dart
// test/config/test_presets_config.dart
test('MU_06 returns exactly 8 presets', () {
  final presets = PresetsConfig.getPresetsForModel('MU_06');
  expect(presets.length, 8);
});
```

## Best Practices

### 1. Follow Existing Patterns

- Use the same structure and naming conventions as existing device entries
- Maintain consistent ordering in preset lists
- Follow the established documentation format

### 2. Validate Against SDK Documentation

- Always cross-reference with official Muse SDK documentation
- Verify preset capabilities match the documented specifications
- Test signal availability matches the preset configuration

### 3. Handle Device Differences

- Implement device-specific signal processing when needed
- Document any special handling requirements
- Provide clear error messages for unsupported operations

### 4. Maintain Backward Compatibility

- Ensure existing device support remains unchanged
- Test that existing functionality still works
- Use feature flags if needed for gradual rollout

### 5. Comprehensive Testing

- Write unit tests for preset configuration
- Test integration with the complete signal processing pipeline
- Verify UI components work correctly with new presets

### 6. Documentation

- Update all relevant documentation
- Provide clear examples and usage instructions
- Document any device-specific limitations or requirements

## Troubleshooting

### Common Issues

1. **Preset Not Found**: Ensure the preset is defined in `allPresetsMap`
2. **Wrong Signal Types**: Verify the `PresetInfo` configuration matches SDK documentation
3. **Device Not Recognized**: Check the model name matches the SDK exactly
4. **Signal Processing Errors**: Implement device-specific signal handling if needed

### Debug Steps

1. Check device model detection in logs
2. Verify preset list is returned correctly
3. Test individual preset application
4. Monitor signal data collection

## Conclusion

Adding support for new Muse device models requires careful attention to preset configuration, device-specific requirements, and comprehensive testing. By following this tutorial and the established patterns in the codebase, you can successfully integrate new devices while maintaining the existing functionality and code quality.

Remember to always refer to the official Muse SDK documentation for the most accurate and up-to-date information about device capabilities and preset specifications.
