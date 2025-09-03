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

## Step 1: Update PresetsConfig.kt

The first step is to update the `modelPresetNames` map in `PresetsConfig.kt` to include the new device model and its supported presets.

### Location
`android/app/src/main/kotlin/com/example/muse_app/config/PresetsConfig.kt`

### Example: Adding MU_06 Support

```kotlin
private val modelPresetNames: Map<String, List<String>> = mapOf(
    "MU_05" to listOf(
        "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23", "PRESET_54",
        "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53", "PRESET_55",
        "PRESET_60", "PRESET_61", "PRESET_63"
    ),
    "MU_06" to listOf(  // New device model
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
```

### Key Points

- **Model Name**: Use the exact model identifier from the Muse SDK (e.g., "MU_06", "MS_03")
- **Preset List**: Include all presets supported by the device according to SDK documentation
- **Order**: Maintain consistent ordering (typically EEG-only presets first, then combined presets)

## Step 2: Add Missing Preset Definitions

If the new device supports presets that aren't already defined in `allPresetsMap`, you need to add them.

### Finding Missing Presets

1. Check the Muse SDK documentation for the new device
2. Compare the device's supported presets with existing `allPresetsMap` entries
3. Add any missing presets with complete configuration details

### Example: Adding a New Preset

```kotlin
private val allPresetsMap: Map<String, PresetInfo> = mapOf(
    // ... existing presets ...
    
    "PRESET_NEW" to PresetInfo(
        preset = MusePreset.PRESET_NEW,
        name = "PRESET_NEW",
        description = "4 CH EEG, 12 bit @ 256 Hz, PPG @ 64 Hz, 52 Hz accelerometer/gyro, 0.1 Hz battery, 32 Hz DRL/REF",
        supportsEeg = true,
        supportsPpg = true,
        supportsOptics = false,
        supportsThermistor = false
    )
)
```

### PresetInfo Properties

- **preset**: The MusePreset enum value from the SDK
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

**MS_03 (Muse S)**: PPG must be derived from optics data
```kotlin
// PPG must be calculated from optics channels
val ppgData = derivePpgFromOptics(opticsData)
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
    com.choosemuse.libmuse.MuseModel.MU_06 -> "Muse 2 Gen 3"
    com.choosemuse.libmuse.MuseModel.MS_03 -> "Muse S"
    else -> "Unknown"
}
```

### Implementation Locations

- **DeviceInfoMapper.kt**: Device identification and channel configuration
- **MuseService.kt**: Signal processing and data handling
- **Signal processing classes**: Device-specific signal derivation logic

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

- **MU_05** (Muse 2): Supports presets 20-63 (EEG + PPG combinations)
- **MU_06** (Muse 2 2024): Supports presets 20, 21, 22, 23, 50, 51, 52, 53 (EEG + PPG combinations)
- **MS_03** (Muse S): Supports presets 1021-1046 (EEG + fNIR combinations)
```

## Step 5: Testing

Implement comprehensive testing for the new device support.

### Unit Tests

Create tests to verify preset configuration:

```kotlin
@Test
fun `MU_06 model returns correct presets`() {
    val presets = PresetsConfig.getPresetsForModel("MU_06")
    
    assertEquals(8, presets.size)
    assertTrue(presets.any { it.name == "PRESET_20" })
    assertTrue(presets.any { it.name == "PRESET_21" })
    // ... verify all expected presets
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

### 1. Update PresetsConfig.kt

```kotlin
private val modelPresetNames: Map<String, List<String>> = mapOf(
    // ... existing entries ...
    "MU_06" to listOf(
        "PRESET_20", "PRESET_21", "PRESET_22", "PRESET_23",
        "PRESET_50", "PRESET_51", "PRESET_52", "PRESET_53"
    ),
    // ... rest of entries ...
)
```

### 2. Update DeviceInfoMapper.kt

```kotlin
val family = when (model) {
    com.choosemuse.libmuse.MuseModel.MU_02 -> "Muse 2"
    com.choosemuse.libmuse.MuseModel.MU_06 -> "Muse 2 Gen 3"  // Added
    else -> "Unknown"
}
```

### 3. Update Documentation

```markdown
- **MU_06** (Muse 2 2024): Supports presets 20, 21, 22, 23, 50, 51, 52, 53 (EEG + PPG combinations)
```

### 4. Add Tests

```kotlin
@Test
fun `MU_06 returns exactly 8 presets`() {
    val presets = PresetsConfig.getPresetsForModel("MU_06")
    assertEquals(8, presets.size)
}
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
