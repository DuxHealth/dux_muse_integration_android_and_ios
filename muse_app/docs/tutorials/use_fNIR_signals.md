# fNIR/Optics Signal Process Tutorial

This tutorial provides a concise guide to the complete fNIR/Optics signal process from UI interaction through successful signal acquisition and data streaming.

## Overview

fNIR (functional Near-Infrared Spectroscopy) is a non-invasive optical technique used to measure blood oxygenation and hemodynamic changes in the brain. In our app, **fNIR is an alias for "Optics"** - the term Muse uses in their SDK for this signal type.

**Important**: On MS_03 devices, PPG data is derived from Optics signals, meaning both fNIR analysis and heart rate detection come from the same optical data stream.

The fNIR/Optics signal process follows a two-stage flow: **Start fNIR** → **Stop fNIR**. Each stage involves UI interactions, controller methods, platform channel calls, and native SDK operations, with real-time data streaming flowing back through reactive streams.

### fNIR/Optics Signal Process Flow

```
User Clicks "Start fNIR"
    ↓
main.dart::_startFnirFor()
    ↓
MuseController::startFnir()
    ↓
MuseController::canStartSignal() [validation]
    ↓
MuseController::_ensureTxOn() [ensure data transmission]
    ↓
MusePlatformChannel::startFnir()
    ↓
MusePlatformChannel::_invokeSignalControl()
    ↓
Native: MethodChannel.invokeMethod('startFnir')
    ↓
Android MainActivity::startFnir()
    ↓
MuseService::startFnir()
    ↓
MuseService::registerTypeForDevices(OPTICS)
    ↓
Muse.registerDataListener(OPTICS)
    ↓
Update DeviceSignalState.isFnirActive = true
    ↓
Notify UI via _signalsController
    ↓
[OPTICS data packets stream via EventChannel]
    ↓
MusePlatformChannel::_sharedEvents (EventChannel stream)
    ↓
MuseController::_handleEvent() → _handleDataPacket()
    ↓
Update DeviceSignalState.fnirCount++
    ↓
main.dart::_setupControllerSubscriptions() → signals$.listen()
    ↓
[UI shows fNIR active with packet count]

User Clicks "Stop fNIR"
    ↓
main.dart::_stopFnirFor()
    ↓
MuseController::stopFnir()
    ↓
MusePlatformChannel::stopFnir()
    ↓
MusePlatformChannel::_invokeSignalControl()
    ↓
Native: MethodChannel.invokeMethod('stopFnir')
    ↓
Android MainActivity::stopFnir()
    ↓
MuseService::stopFnir()
    ↓
MuseService::unregisterTypeForDevices(OPTICS)
    ↓
Muse.unregisterDataListener(OPTICS)
    ↓
Update DeviceSignalState.isFnirActive = false
    ↓
MuseController::_maybeTxOff() [stop data transmission if no other signals]
    ↓
Notify UI via _signalsController
    ↓
[UI shows fNIR inactive]
```

## Table of Contents

1. [Stage 1: Start fNIR Signal](#stage-1-start-fnir-signal)
2. [Stage 2: Stop fNIR Signal](#stage-2-stop-fnir-signal)
3. [Device-Specific Considerations](#device-specific-considerations)

## Stage 1: Start fNIR Signal

**Purpose**: Begin fNIR/Optics signal acquisition and start receiving hemodynamic data.

**Process**: UI button click → Controller validation → Platform channel → Native SDK registration → Data streaming via EventChannel → UI updates.

```dart
// UI Button Handler (main.dart:508-513)
Future<void> _startFnirFor(String deviceId) async {
  final success = await _controller.startFnir(deviceId);
  if (!success && mounted) {
    _showUnsupportedSignalError(context, 'FNIR (Optics)', _deviceSignals[deviceId]?.currentPreset);
  }
}

// Controller Method (muse_controller.dart:371-397)
Future<bool> startFnir(String deviceId) async {
  try {
    // Validate signal support before starting
    if (!canStartSignal(deviceId, 'optics')) {
      final state = _deviceSignals[deviceId];
      _log.warn('Cannot start fNIR: not supported by current preset (${state?.currentPreset ?? "None"}) for device $deviceId');
      return false;
    }
    
    _log.info('Starting fNIR for $deviceId');
    if (!await _ensureTxOn(deviceId)) return false;
    final ok = await _channel.startFnir(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isFnirActive = true;
        state.fnirCount = 0;
        _signalsController.add(Map.from(_deviceSignals));
      }
      return true;
    }
    return false;
  } catch (e) {
    _log.error('Failed to start fNIR for device $deviceId: $e');
    return false;
  }
}

// Platform Channel (muse_platform_channel.dart:281)
Future<bool> startFnir([String? deviceId]) => _invokeSignalControl('startFnir', deviceId);

// Platform Channel Invoke (muse_platform_channel.dart:470-479)
Future<bool> _invokeSignalControl(String method, [String? deviceId]) async {
  try {
    final Map<String, dynamic>? arguments = deviceId != null ? {'deviceId': deviceId} : null;
    final bool result = await _methodChannel.invokeMethod(method, arguments);
    return result;
  } on PlatformException catch (e) {
    _log.error('Error invoking $method${deviceId != null ? ' for device $deviceId' : ''}: ${e.message}');
    return false;
  }
}
```

## Stage 2: Stop fNIR Signal

**Purpose**: Stop fNIR/Optics signal acquisition and clean up resources.

**Process**: UI button click → Controller method → Platform channel → Native SDK unregistration → State updates → Optional data transmission shutdown.

```dart
// UI Button Handler (main.dart:515-517)
Future<void> _stopFnirFor(String deviceId) async {
  await _controller.stopFnir(deviceId);
}

// Controller Method (muse_controller.dart:402-413)
Future<void> stopFnir(String deviceId) async {
  _log.info('Stopping fNIR for $deviceId');
  final ok = await _channel.stopFnir(deviceId);
  if (ok) {
    final state = _deviceSignals[deviceId];
    if (state != null) {
      state.isFnirActive = false;
      _signalsController.add(Map.from(_deviceSignals));
    }
    await _maybeTxOff(deviceId);
  }
}

// Platform Channel (muse_platform_channel.dart:282)
Future<bool> stopFnir([String? deviceId]) => _invokeSignalControl('stopFnir', deviceId);
```

## Device-Specific Considerations

### MS_03 (MuseS-C378) Devices

MS_03 devices use Optics as the primary source for both fNIR and PPG data:

```dart
Future<void> startMs03OpticsAcquisition(String deviceId) async {
  // For MS_03, start optics first (this enables both fNIR and PPG)
  await museController.startFnir(deviceId);
  
  // Optionally start PPG for heart rate data derived from optics
  if (museController.canStartSignal(deviceId, 'ppg')) {
    await museController.startPpg(deviceId);
  }
}
```

### MU_05 (MuseS-A08C) Devices

MU_05 devices support both direct fNIR/Optics and dedicated PPG sensors:

```dart
Future<void> startMu05OpticsAcquisition(String deviceId) async {
  // MU_05 supports direct fNIR/Optics acquisition
  await museController.startFnir(deviceId);
  
  // MU_05 also supports dedicated PPG sensors (independent of optics)
  if (museController.canStartSignal(deviceId, 'ppg')) {
    await museController.startPpg(deviceId);
  }
}
```

## Summary

This tutorial covered the essential fNIR/Optics signal process for the Muse SDK Dart API:

1. **Start fNIR Signal**: Validate support, ensure data transmission, register native listeners, and begin data streaming
2. **Stop fNIR Signal**: Unregister listeners, update state, and optionally stop data transmission
3. **Device-Specific Handling**: Different approaches for MS_03 (optics-derived PPG) vs MU_05 (direct + dedicated PPG)

### Key Architecture Benefits

**MuseController (Recommended for UI)**:
- Signal support validation with user-friendly error messages
- Automatic data transmission management
- Per-device signal state tracking with packet counts
- Reactive streams for real-time UI updates

**MusePlatformChannel (For Advanced Usage)**:
- Direct platform channel communication
- Raw data streams from native side
- Technical error messages
- Stateless operations

### Important Notes

- **fNIR = Optics**: In our app, fNIR is an alias for Muse's "Optics" signal type
- **MS_03 PPG Derivation**: On MS_03 devices, PPG data is derived from Optics signals
- **Data Transmission**: The controller automatically manages data transmission (TX) state
- **Signal Validation**: Always check signal support before starting to avoid errors

The Muse SDK provides a powerful platform for fNIR/Optics signal acquisition and hemodynamic analysis. By using MuseController for UI components and following the signal flow outlined above, you can create reliable applications that effectively capture and process optical brain activity data from Muse devices.

For information about device presets and signal configuration, see the [Presets Tutorial](manage_device_presets.md).