# How to Add Support for New Muse Signal Types

This tutorial explains how to extend the existing Dart codebase to support new Muse signal types like accelerometer, gyroscope, or other sensor data. You'll learn the three-layer architecture pattern used in this codebase and how to implement each layer consistently.

## Table of Contents

1. [Overview](#overview)
2. [Architecture Overview](#architecture-overview)
3. [Native Layer Implementation](#native-layer-implementation)
4. [Dart Logic Layer Implementation](#dart-logic-layer-implementation)
5. [Dart API Layer Implementation](#dart-api-layer-implementation)
6. [Preset Configuration](#preset-configuration)
7. [Complete Example: Accelerometer Support](#complete-example-accelerometer-support)
8. [Best Practices](#best-practices)

## Overview

The Muse SDK supports various signal types beyond the basic EEG, PPG, and fNIR signals. To add support for new signal types like accelerometer, gyroscope, or other sensors, you need to implement changes across three layers:

1. **Native Layer**: Android/iOS platform-specific code
2. **Dart Logic Layer**: Business logic and state management
3. **Dart API Layer**: High-level controller interface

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

## Native Layer Implementation

### Android (Kotlin)

In the Android native code, you'll need to:

1. **Add signal type constants**:
```kotlin
// In your constants file
object MuseSignalTypes {
    const val ACCELEROMETER = "ACCELEROMETER"
    const val GYROSCOPE = "GYROSCOPE"
    // ... other signal types
}
```

2. **Implement signal start/stop methods**:
```kotlin
class MuseBridge {
    fun startAccelerometer(deviceId: String): Boolean {
        // Implementation using Muse SDK
        return museDevice?.startAccelerometer() ?: false
    }
    
    fun stopAccelerometer(deviceId: String): Boolean {
        // Implementation using Muse SDK
        return museDevice?.stopAccelerometer() ?: false
    }
}
```

3. **Handle data streaming**:
```kotlin
// In your data handling code
private fun onAccelerometerDataReceived(data: AccelerometerData) {
    val packet = mapOf(
        "deviceId" to deviceId,
        "type" to "ACCELEROMETER",
        "payload" to mapOf(
            "timestamp" to System.currentTimeMillis(),
            "channels" to mapOf(
                "X" to data.x,
                "Y" to data.y,
                "Z" to data.z
            )
        ),
        "timestamp" to System.currentTimeMillis()
    )
    
    // Send to Flutter via EventChannel
    eventSink?.success(packet)
}
```

### iOS (Swift)

In the iOS native code, implement similar patterns:

1. **Add signal type constants**:
```swift
struct MuseSignalTypes {
    static let accelerometer = "ACCELEROMETER"
    static let gyroscope = "GYROSCOPE"
    // ... other signal types
}
```

2. **Implement signal control methods**:
```swift
class MuseBridge {
    func startAccelerometer(deviceId: String) -> Bool {
        // Implementation using Muse SDK
        return museDevice?.startAccelerometer() ?? false
    }
    
    func stopAccelerometer(deviceId: String) -> Bool {
        // Implementation using Muse SDK
        return museDevice?.stopAccelerometer() ?? false
    }
}
```

3. **Handle data streaming**:
```swift
// In your data handling code
func onAccelerometerDataReceived(_ data: AccelerometerData) {
    let packet: [String: Any] = [
        "deviceId": deviceId,
        "type": "ACCELEROMETER",
        "payload": [
            "timestamp": Date().timeIntervalSince1970 * 1000,
            "channels": [
                "X": data.x,
                "Y": data.y,
                "Z": data.z
            ]
        ],
        "timestamp": Date().timeIntervalSince1970 * 1000
    ]
    
    // Send to Flutter via EventChannel
    eventSink?(packet)
}
```

## Dart Logic Layer Implementation

### MusePlatformChannel Extensions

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

### Data Streams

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

## Dart API Layer Implementation

### MuseController Extensions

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
        state.accelerometerCount = 0;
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
        state.gyroscopeCount = 0;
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

### DeviceSignalState Extensions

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

### Stream Setup in MuseController

Add stream setup logic in the `_setupDeviceSignalStreams` method:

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

### Stream Cleanup

Add cleanup logic in the `_cleanupDeviceSignalStreams` method:

```dart
// Cleanup accelerometer stream
state.accelerometerSub?.cancel();
state.accelerometerSub = null;

// Cleanup gyroscope stream
state.gyroscopeSub?.cancel();
state.gyroscopeSub = null;
```

## Preset Configuration

New signal types need to be configured in the preset system to determine which devices support them. See the [Presets Tutorial](presets.md) for detailed information on how to configure signal support.

Briefly, you'll need to:

1. **Add signal type constants** to the preset system
2. **Configure device support** for the new signal types
3. **Update preset validation** to check signal support

## Complete Example: Accelerometer Support

Here's a complete example showing how to add accelerometer support:

### 1. Native Layer (Android Kotlin)

```kotlin
// Add to your MuseBridge class
fun startAccelerometer(deviceId: String): Boolean {
    return try {
        val device = connectedDevices[deviceId]
        device?.startAccelerometer() ?: false
    } catch (e: Exception) {
        Log.e("MuseBridge", "Failed to start accelerometer: $e")
        false
    }
}

fun stopAccelerometer(deviceId: String): Boolean {
    return try {
        val device = connectedDevices[deviceId]
        device?.stopAccelerometer() ?: false
    } catch (e: Exception) {
        Log.e("MuseBridge", "Failed to stop accelerometer: $e")
        false
    }
}

// Add to your data handling
private fun onAccelerometerData(data: AccelerometerData) {
    val packet = mapOf(
        "deviceId" to currentDeviceId,
        "type" to "ACCELEROMETER",
        "payload" to mapOf(
            "timestamp" to System.currentTimeMillis(),
            "channels" to mapOf(
                "X" to data.x,
                "Y" to data.y,
                "Z" to data.z
            )
        ),
        "timestamp" to System.currentTimeMillis()
    )
    
    eventSink?.success(packet)
}
```

### 2. Dart Logic Layer

```dart
// Add to MusePlatformChannel
Future<bool> startAccelerometer([String? deviceId]) => _invokeSignalControl('startAccelerometer', deviceId);
Future<bool> stopAccelerometer([String? deviceId]) => _invokeSignalControl('stopAccelerometer', deviceId);

Stream<Map<String, dynamic>> get accelerometerStream => _signalEventsOf('ACCELEROMETER');

Stream<Map<String, dynamic>> accelerometerStreamFor(String deviceId) {
  return _dataPacketEvents.where((data) =>
    data['deviceId'] == deviceId && data['type'] == 'ACCELEROMETER');
}
```

### 3. Dart API Layer

```dart
// Add to MuseController
Future<void> startAccelerometer(String deviceId) async {
  try {
    _log.info('Starting accelerometer measurement for $deviceId');
    final ok = await _channel.startAccelerometer(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isAccelerometerActive = true;
        state.accelerometerCount = 0;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  } catch (e) {
    _log.error('Failed to start accelerometer measurement for device $deviceId: $e');
  }
}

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
```

### 4. Usage in UI

```dart
class AccelerometerExample extends StatefulWidget {
  @override
  _AccelerometerExampleState createState() => _AccelerometerExampleState();
}

class _AccelerometerExampleState extends State<AccelerometerExample> {
  final MuseController _museController = MuseController.createDefault();
  final MusePlatformChannel _channel = MusePlatformChannel();
  
  String? _connectedDeviceId;
  List<Map<String, dynamic>> _accelerometerData = [];

  @override
  void initState() {
    super.initState();
    _setupAccelerometerListener();
  }

  void _setupAccelerometerListener() {
    if (_connectedDeviceId != null) {
      _channel.accelerometerStreamFor(_connectedDeviceId!).listen((data) {
        setState(() {
          _accelerometerData.add(data);
          if (_accelerometerData.length > 100) {
            _accelerometerData.removeAt(0);
          }
        });
      });
    }
  }

  Future<void> _startAccelerometer() async {
    if (_connectedDeviceId != null) {
      await _museController.startAccelerometer(_connectedDeviceId!);
    }
  }

  Future<void> _stopAccelerometer() async {
    if (_connectedDeviceId != null) {
      await _museController.stopAccelerometer(_connectedDeviceId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Accelerometer Example')),
      body: Column(
        children: [
          ElevatedButton(
            onPressed: _startAccelerometer,
            child: Text('Start Accelerometer'),
          ),
          ElevatedButton(
            onPressed: _stopAccelerometer,
            child: Text('Stop Accelerometer'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _accelerometerData.length,
              itemBuilder: (context, index) {
                final data = _accelerometerData[_accelerometerData.length - 1 - index];
                final channels = data['payload']['channels'] as Map<String, dynamic>;
                
                return ListTile(
                  title: Text('X: ${channels['X']?.toStringAsFixed(2)}, Y: ${channels['Y']?.toStringAsFixed(2)}, Z: ${channels['Z']?.toStringAsFixed(2)}'),
                  subtitle: Text('${DateTime.fromMillisecondsSinceEpoch(data['timestamp'])}'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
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

## Summary

Adding support for new Muse signal types requires implementing changes across three layers:

1. **Native Layer**: Platform-specific signal control and data handling
2. **Dart Logic Layer**: Platform channel communication and data streaming
3. **Dart API Layer**: High-level controller interface and state management

By following the established patterns in this codebase, you can ensure consistency and maintainability while extending the system's capabilities. Remember to:

- Follow the existing naming conventions and patterns
- Implement proper state management and cleanup
- Add comprehensive error handling and logging
- Update the preset system for signal support
- Provide clear documentation and examples

For detailed information about preset configuration and signal support, see the [Presets Tutorial](presets.md).
