# Using EEG Signals from Muse Devices

This tutorial explains how to start and stop EEG signal acquisition from Muse devices. You'll learn the complete process flow from UI interaction to native signal handling.

## Overview

The EEG start/stop process involves multiple layers:
- **UI Layer**: Button clicks trigger signal control
- **Controller Layer**: MuseController manages signal state and validation
- **Platform Channel**: Bridge between Dart and native code
- **Native Layer**: Android/iOS Muse SDK handles actual signal registration

## Process Flow

### Start EEG Process

**1. UI Button Click**
```dart
// lib/main.dart:929
(state.isEegActive ? () => _stopEegFor(device.id) : () => _startEegFor(device.id))
```

**2. Main App Handler**
```dart
// lib/main.dart:486-491
Future<void> _startEegFor(String deviceId) async {
  final success = await _controller.startEeg(deviceId);
  if (!success && mounted) {
    _showUnsupportedSignalError(context, 'EEG', _deviceSignals[deviceId]?.currentPreset);
  }
}
```

**3. Controller Validation & State Management**
```dart
// lib/controllers/muse_controller.dart:273-299
Future<bool> startEeg(String deviceId) async {
  try {
    if (!canStartSignal(deviceId, 'eeg')) {
      return false;
    }
    
    final success = await _platformChannel.startEeg(deviceId);
    if (success) {
      _updateSignalState(deviceId, (state) => state.copyWith(isEegActive: true));
      _ensureTxOn(deviceId);
    }
    return success;
  } catch (e) {
    _handleError('Failed to start EEG', e);
    return false;
  }
}
```

**4. Platform Channel Bridge**
```dart
// lib/services/muse_platform_channel.dart:270-280
Future<bool> startEeg(String deviceId) async {
  try {
    final result = await _channel.invokeMethod('startEeg', {'deviceId': deviceId});
    return result == true;
  } catch (e) {
    _logError('Failed to start EEG', e);
    return false;
  }
}
```

**5. Native Method Invocation**
```kotlin
// android/app/src/main/kotlin/com/example/muse_app/MainActivity.kt:290-300
override fun onMethodCall(call: MethodCall, result: Result) {
  when (call.method) {
    "startEeg" -> {
      val deviceId = call.argument<String>("deviceId")
      museService.startEeg(deviceId)
      result.success(true)
    }
  }
}
```

**6. Native Signal Registration**
```kotlin
// android/app/src/main/kotlin/com/example/muse_app/muse/MuseService.kt:320-330
fun startEeg(deviceId: String) {
  val device = getDevice(deviceId)
  device?.let {
    it.registerTypeForDevices("EEG")
    _logInfo("EEG signal registration started for device: $deviceId")
  }
}
```

**7. Signal Data Reception**
```kotlin
// android/app/src/main/kotlin/com/example/muse_app/muse/MuseService.kt:400-420
override fun onDataReceived(packet: DataPacket) {
  when (packet.type) {
    DataPacketType.EEG -> {
      val eegData = packet.values()
      _sendEegData(deviceId, eegData)
    }
  }
}
```

### Stop EEG Process

**1. UI Button Click**
```dart
// lib/main.dart:929
(state.isEegActive ? () => _stopEegFor(device.id) : () => _startEegFor(device.id))
```

**2. Main App Handler**
```dart
// lib/main.dart:500-505
Future<void> _stopEegFor(String deviceId) async {
  await _controller.stopEeg(deviceId);
}
```

**3. Controller State Management**
```dart
// lib/controllers/muse_controller.dart:301-315
Future<void> stopEeg(String deviceId) async {
  try {
    await _platformChannel.stopEeg(deviceId);
    _updateSignalState(deviceId, (state) => state.copyWith(isEegActive: false));
    _maybeTxOff(deviceId);
  } catch (e) {
    _handleError('Failed to stop EEG', e);
  }
}
```

**4. Platform Channel Bridge**
```dart
// lib/services/muse_platform_channel.dart:282-292
Future<void> stopEeg(String deviceId) async {
  try {
    await _channel.invokeMethod('stopEeg', {'deviceId': deviceId});
  } catch (e) {
    _logError('Failed to stop EEG', e);
  }
}
```

**5. Native Method Invocation**
```kotlin
// android/app/src/main/kotlin/com/example/muse_app/MainActivity.kt:300-310
override fun onMethodCall(call: MethodCall, result: Result) {
  when (call.method) {
    "stopEeg" -> {
      val deviceId = call.argument<String>("deviceId")
      museService.stopEeg(deviceId)
      result.success(true)
    }
  }
}
```

**6. Native Signal Unregistration**
```kotlin
// android/app/src/main/kotlin/com/example/muse_app/muse/MuseService.kt:330-340
fun stopEeg(deviceId: String) {
  val device = getDevice(deviceId)
  device?.let {
    it.unregisterTypeForDevices("EEG")
    _logInfo("EEG signal registration stopped for device: $deviceId")
  }
}
```

## Function Call Diagram

```
UI Button Click
    ↓
MainApp._startEegFor()
    ↓
MuseController.startEeg()
    ↓
MusePlatformChannel.startEeg()
    ↓
MainActivity.onMethodCall()
    ↓
MuseService.startEeg()
    ↓
Device.registerTypeForDevices("EEG")
    ↓
Native Muse SDK
    ↓
DataPacketType.EEG packets
    ↓
MuseService.onDataReceived()
    ↓
Platform Channel data stream
    ↓
Dart application
```

## Key Components

### MuseController
- **Purpose**: Facade for signal management
- **Key Methods**: `startEeg()`, `stopEeg()`, `canStartSignal()`
- **State Management**: Updates `DeviceSignalState` for UI binding

### MusePlatformChannel
- **Purpose**: Bridge between Dart and native code
- **Key Methods**: `startEeg()`, `stopEeg()`, `eegStreamFor()`
- **Data Streaming**: Provides reactive streams for real-time data

### MuseService (Android)
- **Purpose**: Native signal registration and data handling
- **Key Methods**: `startEeg()`, `stopEeg()`, `onDataReceived()`
- **Signal Types**: Manages EEG, PPG, and other signal registrations

## Usage Example

```dart
// Start EEG acquisition
final success = await museController.startEeg(deviceId);
if (success) {
  print('EEG acquisition started');
} else {
  print('Failed to start EEG - check device preset');
}

// Listen to EEG data
museController.signals$.listen((signals) {
  final deviceSignal = signals[deviceId];
  if (deviceSignal?.isEegActive == true) {
    print('EEG packets received: ${deviceSignal.eegCount}');
  }
});

// Stop EEG acquisition
await museController.stopEeg(deviceId);
```

## Best Practices

1. **Check Signal Support**: Always verify the device preset supports EEG before starting
2. **Monitor State**: Use `signals$` stream to track signal activity
3. **Handle Errors**: Implement proper error handling for unsupported signals
4. **Clean Up**: Always stop signals when done to conserve battery

## Related Tutorials

- [Connection Tutorial](connection_tutorial.md) - Device connection process
- [Device Presets](manage_device_presets.md) - Signal configuration
