# PPG Signal Acquisition Tutorial

This tutorial provides a concise guide to the complete PPG signal acquisition process from UI interaction through successful signal streaming. You'll learn how to start/stop PPG signals, monitor signal quality, and understand device-specific considerations.

## Overview

PPG (Photoplethysmography) is a non-invasive optical technique used to measure blood volume changes in microvascular tissue. Muse devices use PPG sensors to detect heart rate and pulse patterns by measuring light absorption changes in blood vessels.

**Note**: In this app, fNIR is an alias for Optics (the Muse SDK term for this signal). PPG data is derived from Optics in the MS_03 model.

### PPG Signal Process Flow

```
User Clicks "Start PPG"
    ↓
main.dart::_startPpgFor(deviceId)
    ↓
MuseController::startPpg(deviceId)
    ↓
MuseController::canStartSignal(deviceId, 'ppg') [validation]
    ↓
MuseController::_ensureTxOn(deviceId) [enable data transmission]
    ↓
MusePlatformChannel::startPpg(deviceId)
    ↓
MusePlatformChannel::_invokeSignalControl('startPpg', deviceId)
    ↓
Native: MethodChannel.invokeMethod('startPpg', {'deviceId': deviceId})
    ↓
MainActivity::startPpg(deviceId, result)
    ↓
MuseService::startPpg(deviceId)
    ↓
MuseService::registerTypeForDevices(deviceId, MuseDataPacketType.PPG)
    ↓
[Native SDK registers PPG data type]
    ↓
[Returns success to Flutter]
    ↓
MuseController::_updateDeviceSignalState(deviceId, isPpgActive: true)
    ↓
MuseController::_signalsController.add(_deviceSignals)
    ↓
main.dart::_setupControllerSubscriptions() → signals$.listen()
    ↓
[UI updates to show PPG as active]

User Clicks "Stop PPG"
    ↓
main.dart::_stopPpgFor(deviceId)
    ↓
MuseController::stopPpg(deviceId)
    ↓
MusePlatformChannel::stopPpg(deviceId)
    ↓
MusePlatformChannel::_invokeSignalControl('stopPpg', deviceId)
    ↓
Native: MethodChannel.invokeMethod('stopPpg', {'deviceId': deviceId})
    ↓
MainActivity::stopPpg(deviceId, result)
    ↓
MuseService::stopPpg(deviceId)
    ↓
MuseService::unregisterTypeForDevices(deviceId, MuseDataPacketType.PPG)
    ↓
[Native SDK unregisters PPG data type]
    ↓
[Returns success to Flutter]
    ↓
MuseController::_updateDeviceSignalState(deviceId, isPpgActive: false)
    ↓
MuseController::_maybeTxOff(deviceId) [disable data transmission if no other signals active]
    ↓
MuseController::_signalsController.add(_deviceSignals)
    ↓
main.dart::_setupControllerSubscriptions() → signals$.listen()
    ↓
[UI updates to show PPG as inactive]
```

## Table of Contents

1. [Stage 1: PPG Signal Start](#stage-1-ppg-signal-start)
2. [Stage 2: PPG Signal Stop](#stage-2-ppg-signal-stop)
3. [Device-Specific Considerations](#device-specific-considerations)
4. [Complete Example](#complete-example)

### PPG Signal Types Available

| Signal Type | Description | Sampling Rate | Channels |
|-------------|-------------|---------------|----------|
| **PPG** | Raw photoplethysmography data | 64 Hz | IR, RED, AMBIENT |
| **IS_PPG_GOOD** | PPG signal quality assessment | ~1 Hz | Per-channel boolean |
| **IS_HEART_GOOD** | Heart rate signal quality | ~1 Hz | Single boolean |

### PPG Channels Explained

- **IR (Infrared)**: Infrared light measurement for blood volume detection
- **RED**: Red light measurement for oxygen saturation analysis
- **AMBIENT**: Ambient light measurement for noise compensation

## Stage 1: PPG Signal Start

**Purpose**: Start PPG signal acquisition with validation and data transmission setup.

**Process**: UI button click → Controller validation → Platform channel → Native SDK registration → State updates.

```dart
// UI Button Handler (main.dart:497)
Future<void> _startPpgFor(String deviceId) async {
  final success = await _controller.startPpg(deviceId);
  if (!success && mounted) {
    _showUnsupportedSignalError(context, 'PPG', _deviceSignals[deviceId]?.currentPreset);
  }
}

// Controller Method (muse_controller.dart:322)
Future<bool> startPpg(String deviceId) async {
  try {
    // Validate signal support before starting
    if (!canStartSignal(deviceId, 'ppg')) {
      final state = _deviceSignals[deviceId];
      _log.warn('Cannot start PPG: not supported by current preset (${state?.currentPreset ?? "None"}) for device $deviceId');
      return false;
    }
    
    _log.info('Starting PPG for $deviceId');
    if (!await _ensureTxOn(deviceId)) return false;
    final ok = await _channel.startPpg(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isPpgActive = true;
        state.ppgCount = 0;
        _signalsController.add(Map.from(_deviceSignals));
      }
      return true;
    }
    return false;
  } catch (e) {
    _log.error('Failed to start PPG for device $deviceId: $e');
    return false;
  }
}

// Platform Channel (muse_platform_channel.dart:279)
Future<bool> startPpg([String? deviceId]) => _invokeSignalControl('startPpg', deviceId);

// Native Android (MuseService.kt:338)
fun startPpg(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.PPG)
```

## Stage 2: PPG Signal Stop

**Purpose**: Stop PPG signal acquisition and manage data transmission state.

**Process**: UI button click → Controller method → Platform channel → Native SDK unregistration → State updates.

```dart
// UI Button Handler (main.dart:504)
Future<void> _stopPpgFor(String deviceId) async {
  await _controller.stopPpg(deviceId);
}

// Controller Method (muse_controller.dart:353)
Future<void> stopPpg(String deviceId) async {
  _log.info('Stopping PPG for $deviceId');
  final ok = await _channel.stopPpg(deviceId);
  if (ok) {
    final state = _deviceSignals[deviceId];
    if (state != null) {
      state.isPpgActive = false;
      _signalsController.add(Map.from(_deviceSignals));
    }
    await _maybeTxOff(deviceId);
  }
}

// Platform Channel (muse_platform_channel.dart:280)
Future<bool> stopPpg([String? deviceId]) => _invokeSignalControl('stopPpg', deviceId);

// Native Android (MuseService.kt:346)
fun stopPpg(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.PPG)
```

## Device-Specific Considerations

### MU_05 (MuseS-A08C) Devices

MU_05 devices have dedicated PPG sensors and provide direct PPG signal acquisition:

```dart
void setupMu05PpgHandling(String deviceId) {
  // MU_05 devices support direct PPG acquisition
  final channel = MusePlatformChannel();
  
  channel.ppgStreamFor(deviceId).listen((ppgPacket) {
    final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
    
    // MU_05 provides direct PPG measurements
    final irValue = channels['IR'] as double;
    final redValue = channels['RED'] as double;
    final ambientValue = channels['AMBIENT'] as double;
    
    print('MU_05 PPG - IR: $irValue, RED: $redValue, AMBIENT: $ambientValue');
  });
}
```

### MS_03 (MuseS-C378) Devices

MS_03 devices derive PPG signals from Optics (fNIRS) data rather than dedicated PPG sensors:

```dart
void setupMs03PpgHandling(String deviceId) {
  final channel = MusePlatformChannel();
  
  // MS_03 devices derive PPG from Optics data
  // You need to start both Optics and PPG for MS_03
  channel.fnirStreamFor(deviceId).listen((opticsPacket) {
    final channels = opticsPacket['payload']['channels'] as Map<String, dynamic>;
    
    // MS_03 uses Optics channels for PPG derivation
    print('MS_03 Optics data for PPG derivation:');
    channels.forEach((channelName, value) {
      print('  $channelName: $value');
    });
  });
  
  // PPG stream will contain derived data
  channel.ppgStreamFor(deviceId).listen((ppgPacket) {
    final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
    
    // This PPG data is derived from Optics on MS_03
    print('MS_03 Derived PPG - IR: ${channels['IR']}, RED: ${channels['RED']}');
  });
}

Future<void> startMs03PpgAcquisition(String deviceId) async {
  // For MS_03, you typically need to start both Optics and PPG
  await museController.startFnir(deviceId);  // Start Optics first
  await museController.startPpg(deviceId);   // Then start PPG (derived from Optics)
}
```

## Complete Example

Here's a complete example that demonstrates PPG signal start/stop:

```dart
import 'package:flutter/material.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/device_signal_state.dart';

class PpgSignalExample extends StatefulWidget {
  @override
  _PpgSignalExampleState createState() => _PpgSignalExampleState();
}

class _PpgSignalExampleState extends State<PpgSignalExample> {
  final MuseController _museController = MuseController.createDefault();
  final MusePlatformChannel _channel = MusePlatformChannel();
  
  String? _connectedDeviceId;
  Map<String, DeviceSignalState> _deviceSignals = {};

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    // Listen to device signal states
    _museController.signals$.listen((signals) {
      setState(() {
        _deviceSignals = signals;
      });
    });

    // Listen to raw PPG data
    if (_connectedDeviceId != null) {
      _channel.ppgStreamFor(_connectedDeviceId!).listen((ppgPacket) {
        final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
        print('PPG Data: IR=${channels['IR']}, RED=${channels['RED']}, AMBIENT=${channels['AMBIENT']}');
      });
    }
  }

  Future<void> _startPpgAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    final success = await _museController.startPpg(_connectedDeviceId!);
    if (success) {
      print('PPG signal acquisition started');
    } else {
      print('Failed to start PPG signal acquisition');
    }
  }

  Future<void> _stopPpgAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    await _museController.stopPpg(_connectedDeviceId!);
    print('PPG signal acquisition stopped');
  }

  @override
  Widget build(BuildContext context) {
    final signalState = _connectedDeviceId != null ? _deviceSignals[_connectedDeviceId!] : null;
    final isPpgActive = signalState?.isPpgActive ?? false;

    return Scaffold(
      appBar: AppBar(title: Text('PPG Signal Example')),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: isPpgActive ? _stopPpgAcquisition : _startPpgAcquisition,
              child: Text(isPpgActive ? 'Stop PPG' : 'Start PPG'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPpgActive ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
            if (signalState != null) ...[
              SizedBox(height: 16),
              Text('PPG Packets: ${signalState.ppgCount}'),
              Text('PPG Active: ${signalState.isPpgActive}'),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _museController.dispose();
    super.dispose();
  }
}
```

## Summary

This tutorial covered the complete PPG signal start/stop process for the Muse SDK Dart API:

1. **PPG Signal Start**: UI interaction → Controller validation → Platform channel → Native SDK registration → State updates
2. **PPG Signal Stop**: UI interaction → Controller method → Platform channel → Native SDK unregistration → State updates
3. **Device-Specific Handling**: Different approaches for MU_05 (direct PPG) vs MS_03 (Optics-derived PPG)

### Key Architecture Benefits

**MuseController (Recommended for UI)**:
- Signal support validation before starting
- Automatic data transmission management
- Reactive state updates via streams
- User-friendly error handling

**MusePlatformChannel (For Advanced Usage)**:
- Direct platform channel communication
- Raw data streams from native side
- Technical error messages
- Stateless operations

The Muse SDK provides a clean, reactive interface for PPG signal acquisition. By using MuseController for UI components and following the process flow outlined above, you can create reliable applications that effectively capture heart rate data from Muse devices.

For information about device presets and signal configuration, see the [Presets Tutorial](presets.md).
