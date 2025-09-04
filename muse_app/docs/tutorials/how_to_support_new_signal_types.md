# How to Add Support for New Muse Signal Types

This tutorial explains how to extend the existing Dart codebase to support new Muse signal types like accelerometer, gyroscope, or other sensor data. You'll learn the complete implementation process across all layers of the architecture.

**Note**: This tutorial provides a template for adding new signal types. The current codebase does not yet include accelerometer or gyroscope support - these are used as examples to demonstrate the implementation pattern.

## Table of Contents

1. [Overview](#overview)
2. [Architecture Overview](#architecture-overview)
3. [Complete Implementation Steps](#complete-implementation-steps)
4. [Native Layer Implementation (Android)](#native-layer-implementation-android)
5. [Dart Logic Layer Implementation](#dart-logic-layer-implementation)
6. [Dart API Layer Implementation](#dart-api-layer-implementation)
7. [UI Implementation](#ui-implementation)
8. [Testing](#testing)
9. [Preset Configuration](#preset-configuration)
10. [Complete Example: Accelerometer Support](#complete-example-accelerometer-support)
11. [Best Practices](#best-practices)
12. [Troubleshooting](#troubleshooting)

## Overview

The Muse SDK supports various signal types beyond the basic EEG, PPG, and fNIR signals. To add support for new signal types like accelerometer, gyroscope, or other sensors, you need to implement changes across multiple layers:

1. **Native Layer**: Android/iOS platform-specific code (6+ files)
2. **Dart Logic Layer**: Platform channel communication and data streaming
3. **Dart API Layer**: High-level controller interface and state management
4. **UI Layer**: User interface controls and display
5. **Testing**: Unit tests and integration testing

## Architecture Overview

The codebase follows a layered architecture pattern:

```
┌─────────────────────────────────────────────────────────────┐
│                    UI Layer                                 │
│  (Flutter widgets using MuseController)                    │
└─────────────────────────────┬───────────────────────────────┘
                              │
┌─────────────────────────────▼───────────────────────────────┐
│                Dart API Layer                              │
│  (MuseController - high-level interface)                  │
└─────────────────────────────┬───────────────────────────────┘
                              │
┌─────────────────────────────▼───────────────────────────────┐
│              Dart Logic Layer                              │
│  (MusePlatformChannel - platform communication)           │
└─────────────────────────────┬───────────────────────────────┘
                              │
┌─────────────────────────────▼───────────────────────────────┐
│                Native Layer                                │
│  (Android/iOS Muse SDK integration)                       │
└─────────────────────────────────────────────────────────────┘
```

## Complete Implementation Steps

When adding a new signal type, you must modify the following files in this exact order:

### Native Layer (Android) - 6 Files
1. `android/app/src/main/kotlin/com/example/muse_app/config/Constants.kt` - Add method constants
2. `android/app/src/main/kotlin/com/example/muse_app/muse/MuseService.kt` - Add service methods
3. `android/app/src/main/kotlin/com/example/muse_app/muse/listeners/DataListenerFactory.kt` - Add packet handling
4. `android/app/src/main/kotlin/com/example/muse_app/bridge/FlutterBridge.kt` - Add bridge interface
5. `android/app/src/main/kotlin/com/example/muse_app/MainActivity.kt` - Add callback implementations
6. Build and test the native layer

### Dart Logic Layer - 1 File
7. `lib/services/muse_platform_channel.dart` - Add platform channel methods and streams

### Dart API Layer - 2 Files
8. `lib/models/device_signal_state.dart` - Add state management
9. `lib/controllers/muse_controller.dart` - Add controller methods

### UI Layer - 1 File
10. `lib/main.dart` - Add UI controls

### Testing - 1 File
11. `test/services/muse_platform_channel_test.dart` - Add unit tests

## Native Layer Implementation (Android)

### Step 1: Add Method Channel Constants

Add the method channel constants in `android/app/src/main/kotlin/com/example/muse_app/config/Constants.kt`:

```kotlin
object Methods {
    // ... existing methods ...
    
    // New signal type methods
    const val START_ACCELEROMETER = "startAccelerometer"
    const val STOP_ACCELEROMETER = "stopAccelerometer"
    const val START_GYROSCOPE = "startGyroscope"
    const val STOP_GYROSCOPE = "stopGyroscope"
}
```

### Step 2: Implement Service Methods

Add signal control methods in `android/app/src/main/kotlin/com/example/muse_app/muse/MuseService.kt`:

```kotlin
// --- New Signal Type Controls ---
/**
 * Starts ACCELEROMETER data streaming for specified device(s).
 * 
 * @param deviceId Specific device ID or null for all connected devices
 * @return true if ACCELEROMETER streaming started successfully for all target devices
 */
fun startAccelerometer(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ACCELEROMETER)

/**
 * Stops ACCELEROMETER data streaming for specified device(s).
 * 
 * @param deviceId Specific device ID or null for all connected devices
 * @return true if ACCELEROMETER streaming stopped successfully for all target devices
 */
fun stopAccelerometer(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ACCELEROMETER)

/**
 * Starts GYROSCOPE data streaming for specified device(s).
 * 
 * @param deviceId Specific device ID or null for all connected devices
 * @return true if GYROSCOPE streaming started successfully for all target devices
 */
fun startGyroscope(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.GYROSCOPE)

/**
 * Stops GYROSCOPE data streaming for specified device(s).
 * 
 * @param deviceId Specific device ID or null for all connected devices
 * @return true if GYROSCOPE streaming stopped successfully for all target devices
 */
fun stopGyroscope(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.GYROSCOPE)
```

### Step 3: Update Data Listener Factory

Add packet handling in `android/app/src/main/kotlin/com/example/muse_app/muse/listeners/DataListenerFactory.kt`:

```kotlin
val payload = when (type) {
    // ... existing packet types ...
    
    // New signal types
    MuseDataPacketType.ACCELEROMETER -> buildAccelerometerPayload(packet)
    MuseDataPacketType.GYROSCOPE -> buildGyroscopePayload(packet)
    
    // Quality signals (already implemented in current codebase)
    MuseDataPacketType.IS_GOOD -> buildQualityPayload(packet, "IS_GOOD")
    MuseDataPacketType.IS_PPG_GOOD -> buildQualityPayload(packet, "IS_PPG_GOOD")
    MuseDataPacketType.IS_HEART_GOOD -> buildQualityPayload(packet, "IS_HEART_GOOD")
    
    else -> emptyMap()
}

// Add payload builders
private fun buildAccelerometerPayload(packet: MuseDataPacket): Map<String, Any> {
    return mapOf(
        "timestamp" to packet.timestamp(),
        "channels" to mapOf(
            "X" to packet.getAccelerometerValue(Accelerometer.X),
            "Y" to packet.getAccelerometerValue(Accelerometer.Y),
            "Z" to packet.getAccelerometerValue(Accelerometer.Z)
        )
    )
}

private fun buildGyroscopePayload(packet: MuseDataPacket): Map<String, Any> {
    return mapOf(
        "timestamp" to packet.timestamp(),
        "channels" to mapOf(
            "X" to packet.getGyroscopeValue(Gyroscope.X),
            "Y" to packet.getGyroscopeValue(Gyroscope.Y),
            "Z" to packet.getGyroscopeValue(Gyroscope.Z)
        )
    )
}
```

### Step 4: Update Flutter Bridge Interface

Add callback methods to the interface in `android/app/src/main/kotlin/com/example/muse_app/bridge/FlutterBridge.kt`:

```kotlin
interface Callbacks {
    // ... existing callbacks ...
    
    fun startAccelerometer(deviceId: String?, result: MethodChannel.Result)
    fun stopAccelerometer(deviceId: String?, result: MethodChannel.Result)
    fun startGyroscope(deviceId: String?, result: MethodChannel.Result)
    fun stopGyroscope(deviceId: String?, result: MethodChannel.Result)
}
```

### Step 5: Wire Method Channel Calls

Add method channel handling in the `bind()` method of `FlutterBridge.kt`:

```kotlin
when (call.method) {
    // ... existing methods ...
    
    Constants.Methods.START_ACCELEROMETER -> {
        val deviceId = call.argument<String>("deviceId")
        MuseLogger.d("Calling startAccelerometer with ID: $deviceId", TAG)
        callbacks.startAccelerometer(deviceId, result)
    }
    Constants.Methods.STOP_ACCELEROMETER -> {
        val deviceId = call.argument<String>("deviceId")
        MuseLogger.d("Calling stopAccelerometer with ID: $deviceId", TAG)
        callbacks.stopAccelerometer(deviceId, result)
    }
    Constants.Methods.START_GYROSCOPE -> {
        val deviceId = call.argument<String>("deviceId")
        MuseLogger.d("Calling startGyroscope with ID: $deviceId", TAG)
        callbacks.startGyroscope(deviceId, result)
    }
    Constants.Methods.STOP_GYROSCOPE -> {
        val deviceId = call.argument<String>("deviceId")
        MuseLogger.d("Calling stopGyroscope with ID: $deviceId", TAG)
        callbacks.stopGyroscope(deviceId, result)
    }
}
```

### Step 6: Implement MainActivity Callbacks

Add implementations in `android/app/src/main/kotlin/com/example/muse_app/MainActivity.kt`:

```kotlin
override fun startAccelerometer(deviceId: String?, result: MethodChannel.Result) {
    val ok = museService.startAccelerometer(deviceId)
    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start ACCELEROMETER listener", null)
}

override fun stopAccelerometer(deviceId: String?, result: MethodChannel.Result) {
    val ok = museService.stopAccelerometer(deviceId)
    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to stop ACCELEROMETER listener", null)
}

override fun startGyroscope(deviceId: String?, result: MethodChannel.Result) {
    val ok = museService.startGyroscope(deviceId)
    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start GYROSCOPE listener", null)
}

override fun stopGyroscope(deviceId: String?, result: MethodChannel.Result) {
    val ok = museService.stopGyroscope(deviceId)
    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to stop GYROSCOPE listener", null)
}
```

### Step 7: Build and Test Native Layer

After implementing the native layer, build and test:

```bash
flutter build apk
```

## Dart Logic Layer Implementation

### Step 8: Add Platform Channel Methods

Add new signal control methods to `lib/services/muse_platform_channel.dart`:

```dart
// --- New Signal Type Controls ---
/// Start accelerometer measurement for specified device.
/// 
/// Returns true if successful, false otherwise.
/// 
/// The [deviceId] parameter is optional. If null, applies to all connected devices.
Future<bool> startAccelerometer([String? deviceId]) => _invokeSignalControl('startAccelerometer', deviceId);

/// Stop accelerometer measurement for specified device.
/// 
/// Returns true if successful, false otherwise.
/// 
/// The [deviceId] parameter is optional. If null, applies to all connected devices.
Future<bool> stopAccelerometer([String? deviceId]) => _invokeSignalControl('stopAccelerometer', deviceId);

/// Start gyroscope measurement for specified device.
/// 
/// Returns true if successful, false otherwise.
/// 
/// The [deviceId] parameter is optional. If null, applies to all connected devices.
Future<bool> startGyroscope([String? deviceId]) => _invokeSignalControl('startGyroscope', deviceId);

/// Stop gyroscope measurement for specified device.
/// 
/// Returns true if successful, false otherwise.
/// 
/// The [deviceId] parameter is optional. If null, applies to all connected devices.
Future<bool> stopGyroscope([String? deviceId]) => _invokeSignalControl('stopGyroscope', deviceId);
```

### Step 9: Add Data Streams

Add new data streams for the signal types:

```dart
// --- New Signal Data Streams ---
/// Emits accelerometer data packets. Shape:
/// { deviceId, type: 'ACCELEROMETER', payload: { timestamp, channels: { X: double, Y: double, Z: double } }, timestamp }
Stream<Map<String, dynamic>> get accelerometerStream => _signalEventsOf('ACCELEROMETER');

/// Emits gyroscope data packets. Shape:
/// { deviceId, type: 'GYROSCOPE', payload: { timestamp, channels: { X: double, Y: double, Z: double } }, timestamp }
Stream<Map<String, dynamic>> get gyroscopeStream => _signalEventsOf('GYROSCOPE');

// Per-device filtered streams
Stream<Map<String, dynamic>> accelerometerStreamFor(String deviceId) {
  return _dataPacketEvents.where((data) =>
    data['deviceId'] == deviceId && data['type'] == 'ACCELEROMETER');
}

Stream<Map<String, dynamic>> gyroscopeStreamFor(String deviceId) {
  return _dataPacketEvents.where((data) =>
    data['deviceId'] == deviceId && data['type'] == 'GYROSCOPE');
}
```

**Note**: The current codebase uses `'OPTICS'` as the packet type for fNIR signals, not `'FNIR'`. When implementing new signals, ensure the packet type names match exactly between the native layer and Dart layer.

## Dart API Layer Implementation

### Step 10: Add State Management

Add new state properties to `lib/models/device_signal_state.dart`:

```dart
// === New Signal Activity State ===
/// Whether accelerometer measurement is currently active.
bool isAccelerometerActive = false;

/// Whether gyroscope measurement is currently active.
bool isGyroscopeActive = false;

// === New Packet Counters ===
/// Number of accelerometer packets received.
int accelerometerCount = 0;

/// Number of gyroscope packets received.
int gyroscopeCount = 0;

// === New Stream Subscriptions ===
/// Accelerometer data stream subscription.
StreamSubscription<Map<String, dynamic>>? accelerometerSub;

/// Gyroscope data stream subscription.
StreamSubscription<Map<String, dynamic>>? gyroscopeSub;
```

### Step 11: Update Signal Support

Add signal support checking in the `isSignalSupported` method:

```dart
bool isSignalSupported(String signalType) {
  switch (signalType.toLowerCase()) {
    // ... existing cases ...
    case 'accelerometer':
      return supportsAccelerometer; // Add this to preset support
    case 'gyroscope':
      return supportsGyroscope; // Add this to preset support
    default:
      return false;
  }
}
```

### Step 12: Add Controller Methods

Add new signal control methods to `lib/controllers/muse_controller.dart`:

```dart
// === New Signal Type Commands ===
/// Start accelerometer measurement for a specific device.
/// 
/// The [deviceId] parameter specifies the unique identifier of the device.
Future<void> startAccelerometer(String deviceId) async {
  try {
    _log.info('Starting accelerometer measurement for $deviceId');
    final ok = await _channel.startAccelerometer(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isAccelerometerActive = true;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  } catch (e) {
    _log.error('Failed to start accelerometer measurement for device $deviceId: $e');
  }
}

/// Stop accelerometer measurement for a specific device.
/// 
/// The [deviceId] parameter specifies the unique identifier of the device.
Future<void> stopAccelerometer(String deviceId) async {
  _log.info('Stopping accelerometer measurement for $deviceId');
  final ok = await _channel.stopAccelerometer(deviceId);
  if (ok) {
    final state = _deviceSignals[deviceId];
    if (state != null) {
      state.isAccelerometerActive = false;
      _signalsController.add(Map.from(_deviceSignals));
    }
  }
}

/// Start gyroscope measurement for a specific device.
/// 
/// The [deviceId] parameter specifies the unique identifier of the device.
Future<void> startGyroscope(String deviceId) async {
  try {
    _log.info('Starting gyroscope measurement for $deviceId');
    final ok = await _channel.startGyroscope(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isGyroscopeActive = true;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  } catch (e) {
    _log.error('Failed to start gyroscope measurement for device $deviceId: $e');
  }
}

/// Stop gyroscope measurement for a specific device.
/// 
/// The [deviceId] parameter specifies the unique identifier of the device.
Future<void> stopGyroscope(String deviceId) async {
  _log.info('Stopping gyroscope measurement for $deviceId');
  final ok = await _channel.stopGyroscope(deviceId);
  if (ok) {
    final state = _deviceSignals[deviceId];
    if (state != null) {
      state.isGyroscopeActive = false;
      _signalsController.add(Map.from(_deviceSignals));
    }
  }
}
```

### Step 13: Add Stream Setup

Add stream setup logic in the `_ensureDeviceSubscriptions` method:

```dart
// Setup accelerometer stream
state.accelerometerSub ??= _channel.accelerometerStreamFor(deviceId).listen((data) {
  state.accelerometerCount++;
  _signalsController.add(Map.from(_deviceSignals));
});

// Setup gyroscope stream
state.gyroscopeSub ??= _channel.gyroscopeStreamFor(deviceId).listen((data) {
  state.gyroscopeCount++;
  _signalsController.add(Map.from(_deviceSignals));
});
```

### Step 14: Add Stream Cleanup

Add cleanup logic in the `_teardownDeviceSubscriptions` method:

```dart
// Cleanup accelerometer stream
state.accelerometerSub?.cancel();
state.accelerometerSub = null;

// Cleanup gyroscope stream
state.gyroscopeSub?.cancel();
state.gyroscopeSub = null;
```

## UI Implementation

### Step 15: Add Control Methods

Add signal control methods to `lib/main.dart`:

```dart
/// Start accelerometer measurements for a specific device
Future<void> _startAccelerometerFor(String deviceId) async {
  await _controller.startAccelerometer(deviceId);
}

/// Stop accelerometer measurements for a specific device
Future<void> _stopAccelerometerFor(String deviceId) async {
  await _controller.stopAccelerometer(deviceId);
}

/// Start gyroscope measurements for a specific device
Future<void> _startGyroscopeFor(String deviceId) async {
  await _controller.startGyroscope(deviceId);
}

/// Stop gyroscope measurements for a specific device
Future<void> _stopGyroscopeFor(String deviceId) async {
  await _controller.stopGyroscope(deviceId);
}
```

### Step 16: Add UI Controls

Add signal control buttons in the `_buildSignalControls` method:

```dart
// Accelerometer row
Row(
  children: [
    Expanded(
      child: Tooltip(
        message: state.isSignalSupported('accelerometer') 
          ? 'Start/Stop accelerometer measurements'
          : 'Accelerometer not supported by current preset: ${state.currentPreset ?? "None"}',
        child: ElevatedButton.icon(
          onPressed: state.isSignalSupported('accelerometer') 
            ? (state.isAccelerometerActive 
                ? () => _stopAccelerometerFor(device.id) 
                : () => _startAccelerometerFor(device.id))
            : () => _showDisabledSignalTooltip(context, 'Accelerometer', state.currentPreset),
          icon: Icon(state.isAccelerometerActive ? Icons.stop : Icons.sensors),
          label: Text(state.isAccelerometerActive ? 'Stop Accelerometer' : 'Start Accelerometer'),
          style: ElevatedButton.styleFrom(
            backgroundColor: state.isAccelerometerActive 
              ? Colors.red 
              : (state.isSignalSupported('accelerometer') ? Colors.blue : Colors.grey),
            foregroundColor: Colors.white,
          ),
        ),
      ),
    ),
    const SizedBox(width: 8),
    _counterChip('ACCEL', state.accelerometerCount, state.isAccelerometerActive ? Colors.blue : Colors.grey),
  ],
),

const SizedBox(height: 10),

// Gyroscope row
Row(
  children: [
    Expanded(
      child: Tooltip(
        message: state.isSignalSupported('gyroscope') 
          ? 'Start/Stop gyroscope measurements'
          : 'Gyroscope not supported by current preset: ${state.currentPreset ?? "None"}',
        child: ElevatedButton.icon(
          onPressed: state.isSignalSupported('gyroscope') 
            ? (state.isGyroscopeActive 
                ? () => _stopGyroscopeFor(device.id) 
                : () => _startGyroscopeFor(device.id))
            : () => _showDisabledSignalTooltip(context, 'Gyroscope', state.currentPreset),
          icon: Icon(state.isGyroscopeActive ? Icons.stop : Icons.rotate_right),
          label: Text(state.isGyroscopeActive ? 'Stop Gyroscope' : 'Start Gyroscope'),
          style: ElevatedButton.styleFrom(
            backgroundColor: state.isGyroscopeActive 
              ? Colors.red 
              : (state.isSignalSupported('gyroscope') ? Colors.purple : Colors.grey),
            foregroundColor: Colors.white,
          ),
        ),
      ),
    ),
    const SizedBox(width: 8),
    _counterChip('GYRO', state.gyroscopeCount, state.isGyroscopeActive ? Colors.purple : Colors.grey),
  ],
),
```

## Testing

### Step 17: Add Unit Tests

Add comprehensive tests in `test/services/muse_platform_channel_test.dart`:

```dart
group('New Signal Type APIs', () {
  test('startAccelerometer method exists and is callable', () async {
    // Test method exists
    expect(platformChannel.startAccelerometer, isNotNull);
    
    // Test method call without deviceId
    when(mockMethodChannel.invokeMethod('startAccelerometer', isNull))
        .thenAnswer((_) async => true);
    
    final result = await platformChannel.startAccelerometer();
    expect(result, isTrue);
    verify(mockMethodChannel.invokeMethod('startAccelerometer', isNull)).called(1);
  });

  test('startAccelerometer method works with deviceId', () async {
    const deviceId = 'test_device';
    when(mockMethodChannel.invokeMethod('startAccelerometer', {'deviceId': deviceId}))
        .thenAnswer((_) async => true);
    
    final result = await platformChannel.startAccelerometer(deviceId);
    expect(result, isTrue);
    verify(mockMethodChannel.invokeMethod('startAccelerometer', {'deviceId': deviceId})).called(1);
  });

  test('stopAccelerometer method exists and is callable', () async {
    expect(platformChannel.stopAccelerometer, isNotNull);
    
    when(mockMethodChannel.invokeMethod('stopAccelerometer', isNull))
        .thenAnswer((_) async => true);
    
    final result = await platformChannel.stopAccelerometer();
    expect(result, isTrue);
    verify(mockMethodChannel.invokeMethod('stopAccelerometer', isNull)).called(1);
  });

  test('accelerometerStream is accessible and returns correct type', () {
    final platformChannel = MusePlatformChannel();
    expect(platformChannel.accelerometerStream, isNotNull);
    expect(platformChannel.accelerometerStream, isA<Stream<Map<String, dynamic>>>());
  });

  test('accelerometerStreamFor method works with deviceId', () {
    final platformChannel = MusePlatformChannel();
    const deviceId = 'test_device';
    final stream = platformChannel.accelerometerStreamFor(deviceId);
    
    expect(stream, isNotNull);
    expect(stream, isA<Stream<Map<String, dynamic>>>());
  });

  test('gyroscope methods work correctly', () async {
    // Test startGyroscope
    when(mockMethodChannel.invokeMethod('startGyroscope', isNull))
        .thenAnswer((_) async => true);
    
    final startResult = await platformChannel.startGyroscope();
    expect(startResult, isTrue);
    
    // Test stopGyroscope
    when(mockMethodChannel.invokeMethod('stopGyroscope', isNull))
        .thenAnswer((_) async => true);
    
    final stopResult = await platformChannel.stopGyroscope();
    expect(stopResult, isTrue);
  });
});
```

### Step 18: Run Tests

Test the implementation:

```bash
flutter test test/services/muse_platform_channel_test.dart
```

## Preset Configuration

New signal types need to be configured in the preset system to determine which devices support them.

### Step 19: Update Preset Support

**Important**: The current codebase manages presets in Dart, not Android. Update the preset configuration in `lib/config/presets_config.dart`:

```dart
// Add new signal support to existing presets
const PresetOption(
  name: 'Muse 2',
  description: 'Muse 2 device with EEG, PPG, and accelerometer support',
  supportsEeg: true,
  supportsPpg: true,
  supportsOptics: false,
  supportsThermistor: false,
  supportsAccelerometer: true, // Add this
  supportsGyroscope: true,     // Add this
),
```

### Step 20: Update PresetOption Model

Add support fields to `lib/models/preset_option.dart`:

```dart
class PresetOption {
  final String name;
  final String description;
  final bool supportsEeg;
  final bool supportsPpg;
  final bool supportsOptics;
  final bool supportsThermistor;
  final bool supportsAccelerometer; // Add this
  final bool supportsGyroscope;     // Add this

  const PresetOption({
    required this.name,
    required this.description,
    required this.supportsEeg,
    required this.supportsPpg,
    required this.supportsOptics,
    required this.supportsThermistor,
    required this.supportsAccelerometer, // Add this
    required this.supportsGyroscope,     // Add this
  });

  factory PresetOption.fromMap(Map<String, dynamic> map) {
    return PresetOption(
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      supportsEeg: map['supportsEeg'] as bool? ?? false,
      supportsPpg: map['supportsPpg'] as bool? ?? false,
      supportsOptics: map['supportsOptics'] as bool? ?? false,
      supportsThermistor: map['supportsThermistor'] as bool? ?? false,
      supportsAccelerometer: map['supportsAccelerometer'] as bool? ?? false, // Add this
      supportsGyroscope: map['supportsGyroscope'] as bool? ?? false,         // Add this
    );
  }
}
```

## Complete Example: Accelerometer Support

Here's a complete example showing how to add accelerometer support following all the steps above.

**Note**: This is a template example. The current codebase does not include accelerometer or gyroscope support - these examples demonstrate the implementation pattern for adding new signal types.

### Final Build and Test

After implementing all steps:

```bash
# Build the app
flutter build apk

# Run tests
flutter test test/services/muse_platform_channel_test.dart

# Install and test on device
flutter install
```

## Best Practices

### 1. Follow the Established Pattern

- Use the same method naming convention (`startSignalName`, `stopSignalName`)
- Follow the same error handling pattern
- Use consistent logging messages
- Maintain the same state management approach

### 2. Data Structure Consistency

- Use the same packet structure: `{ deviceId, type, payload, timestamp }`
- Include proper type annotations in documentation
- Use consistent channel naming conventions

### 3. State Management

- Always update the device signal state when starting/stopping signals
- Increment packet counters for active signals
- Properly clean up stream subscriptions

### 4. Error Handling

- Log errors with descriptive messages
- Handle native layer failures gracefully
- Provide meaningful error feedback to users

### 5. Testing

- Test both start and stop functionality
- Verify data streaming works correctly
- Test error conditions and edge cases
- Ensure proper cleanup on dispose

### 6. Documentation

- Document the new signal type in the API
- Provide usage examples
- Include data structure documentation
- Update relevant tutorials and guides

## Troubleshooting

### Common Issues

1. **Signal not starting**: Check that all native layer files are updated
2. **No data received**: Verify packet type mapping in DataListenerFactory
3. **UI not updating**: Ensure state management is properly implemented
4. **Tests failing**: Check method names match between native and Dart layers
5. **Packet type mismatch**: Ensure packet type names match between native and Dart (e.g., 'OPTICS' not 'FNIR')
6. **Quality signals not working**: Use `packet.values()` for IS_GOOD, IS_PPG_GOOD, IS_HEART_GOOD packets

### Debugging Steps

1. **Add logging** to see packet flow:
```dart
// In _dataPacketEvents getter
_log.info('*** DEBUG: Received data packet: type=${packet['type']}, deviceId=${packet['deviceId']}');
```

2. **Check native logs** for method channel calls
3. **Verify packet types** match between native and Dart
4. **Test with known working signals** first

### Verification Checklist

- [ ] Constants added to `Constants.kt`
- [ ] Service methods added to `MuseService.kt`
- [ ] Packet handling added to `DataListenerFactory.kt`
- [ ] Bridge interface updated in `FlutterBridge.kt`
- [ ] Method channel calls wired in `FlutterBridge.kt`
- [ ] MainActivity callbacks implemented
- [ ] Platform channel methods added
- [ ] Data streams added
- [ ] State management added to `DeviceSignalState`
- [ ] Controller methods added
- [ ] Stream setup and cleanup added
- [ ] UI controls added
- [ ] Unit tests added
- [ ] Preset support configured in `lib/config/presets_config.dart` (Dart, not Android)
- [ ] Packet type names match between native and Dart layers
- [ ] Quality signals use `packet.values()` method
- [ ] Build and test successful

## Summary

Adding support for new Muse signal types requires implementing changes across multiple layers:

1. **Native Layer**: 6 files to modify for complete Android support
2. **Dart Logic Layer**: Platform channel communication and data streaming
3. **Dart API Layer**: High-level controller interface and state management
4. **UI Layer**: User interface controls and display
5. **Testing**: Unit tests and integration testing
6. **Preset Configuration**: Signal support configuration in Dart (not Android)

By following the established patterns in this codebase, you can ensure consistency and maintainability while extending the system's capabilities. Remember to:

- Follow the existing naming conventions and patterns
- Implement proper state management and cleanup
- Add comprehensive error handling and logging
- Update the preset system for signal support in `lib/config/presets_config.dart`
- Ensure packet type names match between native and Dart layers
- Use `packet.values()` for quality signals (IS_GOOD, IS_PPG_GOOD, IS_HEART_GOOD)
- Provide clear documentation and examples
- Test thoroughly at each step

**Current Codebase State**: The tutorial provides a template for adding new signal types. Accelerometer and gyroscope support are not yet implemented - they serve as examples of the implementation pattern.

For detailed information about preset configuration and signal support, see the [Presets Tutorial](manage_device_presets.md).