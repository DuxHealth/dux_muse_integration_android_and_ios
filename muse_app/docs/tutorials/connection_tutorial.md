# Muse SDK Dart API Tutorial

This tutorial provides a comprehensive guide to using the Muse SDK Dart API layer for initializing the SDK, scanning for devices, and connecting to Muse EEG devices.

## Table of Contents

1. [Overview](#overview)
2. [Getting Started](#getting-started)
3. [SDK Initialization](#sdk-initialization)
4. [Device Scanning](#device-scanning)
5. [Device Connection](#device-connection)
6. [Real-time Data Streaming](#real-time-data-streaming)
7. [Preset Management](#preset-management)
8. [Signal Control](#signal-control)
9. [Error Handling](#error-handling)
10. [Best Practices](#best-practices)
11. [Complete Example](#complete-example)

## Overview

The Muse SDK Dart API provides a two-layer architecture for interacting with Muse EEG devices through Flutter's platform channels. The high-level `MuseController` provides UI-friendly state management, while the low-level `MusePlatformChannel` handles direct platform communication.

### Key Components

- **MuseController**: High-level UI-friendly controller with state management
- **MusePlatformChannel**: Low-level platform channel service for direct SDK communication
- **MuseDevice**: Device representation model with connection state tracking
- **MuseData**: Comprehensive EEG data structure with derived data support
- **MuseStatus**: Connection status management with enum-based states
- **DeviceSignalState**: Per-device signal state and capability tracking
- **PresetOption**: Device preset configuration and signal support
- **Streams**: Real-time data and event streams with per-device filtering

## Getting Started

### Import the Required Classes

```dart
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_device.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/muse_status.dart';
import 'package:muse_app/models/device_signal_state.dart';
import 'package:muse_app/models/preset_option.dart';
import 'package:muse_app/models/muse_error_event.dart';
```

### Initialize the Muse Controller

```dart
// Create a MuseController with default dependencies (recommended for UI)
final museController = MuseController.createDefault();

// Or create with custom dependencies (for advanced usage)
final museController = MuseController(
  channel: MusePlatformChannel(),
  log: LoggingService(),
);
```

### Architecture Overview

The Muse SDK Dart API uses a two-layer architecture:

**MuseController (High-Level - Recommended for UI)**:
- Stateful application management
- UI-ready reactive streams
- User-friendly error messages with recovery suggestions
- Business logic and validation
- Auto-reconnection and retry management
- Device signal state tracking

**MusePlatformChannel (Low-Level - For Advanced Usage)**:
- Direct platform channel communication
- Raw data streams from native side
- Technical error messages
- Stateless operations
- Used internally by MuseController

## SDK Initialization

Before performing any operations with Muse devices, you must initialize the SDK.

### Basic Initialization

```dart
Future<void> initializeSDK() async {
  try {
    final bool success = await museController.initialize();
    
    if (success) {
      print('SDK initialized successfully');
    } else {
      print('SDK initialization failed or permissions required');
      // The native side will request permissions automatically
    }
  } catch (e) {
    print('Error initializing SDK: $e');
  }
}
```

### Handling Permissions

The SDK initialization may return `false` if permissions are required. The native side will automatically request the necessary permissions:

```dart
Future<void> initializeWithPermissionHandling() async {
  final bool success = await museController.initialize();
  
  if (!success) {
    print('Waiting for permissions...');
    // The native side will request permissions and re-initialize automatically
    // You can listen for status updates to know when ready
  } else {
    print('SDK ready to use');
  }
}
```

### Listen for Initialization Status

```dart
void setupInitializationListener() {
  museController.status$.listen((status) {
    print('SDK Status: $status');
    
    if (status == 'SDK Initialized') {
      print('Ready to scan for devices');
    } else if (status == 'Waiting for permissions...') {
      print('Please grant Bluetooth permissions');
    }
  });
}
```

## Device Scanning

Once the SDK is initialized, you can scan for available Muse devices.

### Start Device Scanning

```dart
Future<void> startScanning() async {
  try {
    await museController.startScan();
    print('Device scanning started');
  } catch (e) {
    print('Error starting scan: $e');
  }
}
```

### Stop Device Scanning

```dart
Future<void> stopScanning() async {
  try {
    await museController.stopScan();
    print('Device scanning stopped');
  } catch (e) {
    print('Error stopping scan: $e');
  }
}
```

### Listen for Device Discovery Events

```dart
void setupDeviceDiscoveryListener() {
  museController.devices$.listen((List<MuseDevice> devices) {
    print('Found ${devices.length} devices:');
    for (final device in devices) {
      print('Device: ${device.name} (${device.id})');
      print('  Signal strength: ${device.rssi} dBm');
      print('  Connection state: ${device.connectionState}');
      print('  Model: ${device.model ?? 'Unknown'}');
      print('  Battery: ${device.batteryLevel ?? 'Unknown'}%');
    }
  });
}
```

### Listen for Scan Status Updates

```dart
void setupScanStatusListener() {
  museController.scanStatus$.listen((scanStatus) {
    print('Scan Status: $scanStatus');
  });
  
  museController.status$.listen((status) {
    print('Overall Status: $status');
  });
}
```

### Check Scanning State

```dart
bool isCurrentlyScanning() {
  return museController.isScanning;
}
```

## Device Connection

### Connect to a Device

```dart
Future<void> connectToDevice(String deviceId) async {
  try {
    await museController.connect(deviceId);
    print('Connection initiated for device: $deviceId');
  } catch (e) {
    print('Error connecting to device: $e');
  }
}
```

### Listen for Connection Status Changes

```dart
void setupConnectionStatusListener() {
  museController.status$.listen((status) {
    print('Connection Status: $status');
  });
  
  museController.devices$.listen((List<MuseDevice> devices) {
    for (final device in devices) {
      if (device.isConnected) {
        print('Device ${device.name} is connected');
        print('  Connection started: ${device.connectionStartTime}');
        print('  Last connection: ${device.lastConnectionTime}');
      }
    }
  });
}
```

### Listen for Device Signal States

```dart
void setupDeviceSignalListener() {
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      print('Device $deviceId signal state:');
      print('  EEG Active: ${signalState.isEegActive}');
      print('  PPG Active: ${signalState.isPpgActive}');
      print('  fNIR Active: ${signalState.isFnirActive}');
      print('  Current Preset: ${signalState.currentPreset ?? 'None'}');
      print('  Supports EEG: ${signalState.supportsEeg}');
      print('  Supports PPG: ${signalState.supportsPpg}');
      print('  Supports fNIR: ${signalState.supportsOptics}');
    });
  });
}
```

### Disconnect from a Device

```dart
Future<void> disconnectDevice(String deviceId) async {
  try {
    await museController.disconnect(deviceId);
    print('Disconnection initiated for device: $deviceId');
  } catch (e) {
    print('Error disconnecting device: $e');
  }
}
```

### Auto-Reconnection

The MuseController automatically handles reconnection attempts with exponential backoff:

```dart
void setupRetryListener() {
  museController.retryAttempts$.listen((ConnectionRetryAttempt attempt) {
    print('Retry attempt ${attempt.attemptNumber} for device ${attempt.deviceId}');
    print('  Target state: ${attempt.targetState}');
    print('  Reason: ${attempt.reason}');
    print('  Timestamp: ${attempt.timestamp}');
  });
}
```

## Real-time Data Streaming

### Start Signal Acquisition

```dart
Future<void> startEegSignal(String deviceId) async {
  try {
    final bool success = await museController.startEeg(deviceId);
    if (success) {
      print('EEG signal acquisition started for device: $deviceId');
    } else {
      print('Failed to start EEG signal acquisition');
    }
  } catch (e) {
    print('Error starting EEG signal: $e');
  }
}

Future<void> startPpgSignal(String deviceId) async {
  try {
    final bool success = await museController.startPpg(deviceId);
    if (success) {
      print('PPG signal acquisition started for device: $deviceId');
    } else {
      print('Failed to start PPG signal acquisition');
    }
  } catch (e) {
    print('Error starting PPG signal: $e');
  }
}

Future<void> startFnirSignal(String deviceId) async {
  try {
    final bool success = await museController.startFnir(deviceId);
    if (success) {
      print('fNIR signal acquisition started for device: $deviceId');
    } else {
      print('Failed to start fNIR signal acquisition');
    }
  } catch (e) {
    print('Error starting fNIR signal: $e');
  }
}
```

### Stop Signal Acquisition

```dart
Future<void> stopEegSignal(String deviceId) async {
  await museController.stopEeg(deviceId);
  print('EEG signal acquisition stopped for device: $deviceId');
}

Future<void> stopPpgSignal(String deviceId) async {
  await museController.stopPpg(deviceId);
  print('PPG signal acquisition stopped for device: $deviceId');
}

Future<void> stopFnirSignal(String deviceId) async {
  await museController.stopFnir(deviceId);
  print('fNIR signal acquisition stopped for device: $deviceId');
}
```

### Listen for Signal State Changes

```dart
void setupSignalStateListener() {
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      print('Device $deviceId signals:');
      print('  EEG: ${signalState.isEegActive} (${signalState.eegCount} packets)');
      print('  PPG: ${signalState.isPpgActive} (${signalState.ppgCount} packets)');
      print('  fNIR: ${signalState.isFnirActive} (${signalState.fnirCount} packets)');
    });
  });
}
```

### Check Signal Support

```dart
void checkSignalSupport(String deviceId) {
  final supportsEeg = museController.canStartSignal(deviceId, 'eeg');
  final supportsPpg = museController.canStartSignal(deviceId, 'ppg');
  final supportsFnir = museController.canStartSignal(deviceId, 'optics');
  
  print('Device $deviceId signal support:');
  print('  EEG: $supportsEeg');
  print('  PPG: $supportsPpg');
  print('  fNIR: $supportsFnir');
  
  // Get error message for unsupported signals
  final eegError = museController.getUnsupportedSignalError(deviceId, 'eeg');
  if (eegError != null) {
    print('EEG Error: $eegError');
  }
}
```

## Preset Management

Muse devices support different presets that determine which signals are available for acquisition.

### Get Supported Presets

```dart
Future<void> getSupportedPresets(String deviceId) async {
  try {
    final List<PresetOption> presets = await museController.getSupportedPresets(deviceId);
    
    print('Supported presets for device $deviceId:');
    for (final preset in presets) {
      print('  ${preset.name}: ${preset.description}');
      print('    Supports EEG: ${preset.supportsEeg}');
      print('    Supports PPG: ${preset.supportsPpg}');
      print('    Supports fNIR: ${preset.supportsOptics}');
      print('    Supports Thermistor: ${preset.supportsThermistor}');
    }
  } catch (e) {
    print('Error getting supported presets: $e');
  }
}
```

### Get Current Preset

```dart
Future<void> getCurrentPreset(String deviceId) async {
  try {
    final String? currentPreset = await museController.getCurrentPreset(deviceId);
    
    if (currentPreset != null) {
      print('Current preset for device $deviceId: $currentPreset');
    } else {
      print('No preset set for device $deviceId');
    }
  } catch (e) {
    print('Error getting current preset: $e');
  }
}
```

### Set Preset

```dart
Future<void> setPreset(String deviceId, String presetName) async {
  try {
    final bool success = await museController.setPreset(deviceId, presetName);
    
    if (success) {
      print('Preset $presetName set successfully for device $deviceId');
    } else {
      print('Failed to set preset $presetName for device $deviceId');
    }
  } catch (e) {
    print('Error setting preset: $e');
  }
}
```

### Fetch and Update Preset Information

```dart
Future<void> updatePresetInfo(String deviceId) async {
  try {
    await museController.fetchPresetInfo(deviceId);
    print('Preset information updated for device $deviceId');
  } catch (e) {
    print('Error updating preset info: $e');
  }
}
```

## Signal Control

### Quality Measurement Controls

```dart
Future<void> startQualityMeasurements(String deviceId) async {
  try {
    // Start EEG quality measurement (electrode contact)
    await museController.startEegQuality(deviceId);
    
    // Start PPG quality measurement
    await museController.startPpgQuality(deviceId);
    
    // Start fNIR quality measurement (artifacts detection)
    await museController.startFnirQuality(deviceId);
    
    // Start artifacts detection (blink, jaw clench, headband fit)
    await museController.startArtifacts(deviceId);
    
    print('Quality measurements started for device $deviceId');
  } catch (e) {
    print('Error starting quality measurements: $e');
  }
}

Future<void> stopQualityMeasurements(String deviceId) async {
  try {
    await museController.stopEegQuality(deviceId);
    await museController.stopPpgQuality(deviceId);
    await museController.stopFnirQuality(deviceId);
    await museController.stopArtifacts(deviceId);
    
    print('Quality measurements stopped for device $deviceId');
  } catch (e) {
    print('Error stopping quality measurements: $e');
  }
}
```

### EEG-Derived Data Controls

```dart
Future<void> startEegDerivedData(String deviceId) async {
  try {
    // Start HSI precision measurement (headband fit quality)
    await museController.startHsiPrecision(deviceId);
    
    // Start band powers measurement (alpha, beta, delta, gamma, theta)
    await museController.startBandPowers(deviceId);
    
    // Start other EEG-derived measurements (notch filtered, variance)
    await museController.startEegDerived(deviceId);
    
    print('EEG-derived data acquisition started for device $deviceId');
  } catch (e) {
    print('Error starting EEG-derived data: $e');
  }
}

Future<void> stopEegDerivedData(String deviceId) async {
  try {
    await museController.stopHsiPrecision(deviceId);
    await museController.stopBandPowers(deviceId);
    await museController.stopEegDerived(deviceId);
    
    print('EEG-derived data acquisition stopped for device $deviceId');
  } catch (e) {
    print('Error stopping EEG-derived data: $e');
  }
}
```

### Listen for Quality Data

```dart
void setupQualityDataListener() {
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      print('Device $deviceId quality measurements:');
      print('  EEG Quality: ${signalState.isEegQualityActive} (${signalState.eegQualityCount} packets)');
      print('  PPG Quality: ${signalState.isPpgQualityActive} (${signalState.ppgQualityCount} packets)');
      print('  Heart Quality: ${signalState.heartQualityCount} packets');
      print('  Artifacts: ${signalState.isArtifactsActive} (${signalState.artifactsCount} packets)');
    });
  });
}
```

### Listen for EEG-Derived Data

```dart
void setupEegDerivedDataListener() {
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      print('Device $deviceId EEG-derived data:');
      print('  HSI Precision: ${signalState.isHsiPrecisionActive} (${signalState.hsiPrecisionCount} packets)');
      print('  Band Powers: ${signalState.isBandPowersActive} (${signalState.bandPowersCount} packets)');
      print('  Other EEG-Derived: ${signalState.isEegDerivedActive} (${signalState.eegDerivedCount} packets)');
    });
  });
}
```

## Error Handling

### Listen for Error Messages

```dart
void setupErrorListener() {
  museController.errorMessage$.listen((String? errorMessage) {
    if (errorMessage != null) {
      print('Error: $errorMessage');
      // Error messages from MuseController are user-friendly with recovery suggestions
    } else {
      print('No errors');
    }
  });
}
```

### Listen for Retry Attempts

```dart
void setupRetryListener() {
  museController.retryAttempts$.listen((ConnectionRetryAttempt attempt) {
    print('Retry attempt ${attempt.attemptNumber} for device ${attempt.deviceId}');
    print('  Target state: ${attempt.targetState}');
    print('  Reason: ${attempt.reason}');
    print('  Timestamp: ${attempt.timestamp}');
    
    if (attempt.metadata != null) {
      print('  Metadata: ${attempt.metadata}');
    }
  });
}
```

### Get Retry Statistics

```dart
void checkRetryStats(String deviceId) {
  final stats = museController.getDeviceRetryStats(deviceId);
  
  print('Retry statistics for device $deviceId:');
  print('  Total attempts: ${stats['totalAttempts']}');
  print('  Remaining attempts: ${stats['remainingAttempts']}');
  print('  Last attempt: ${stats['lastAttempt']}');
  print('  Next retry available: ${stats['nextRetryAvailable']}');
  
  if (stats['estimatedNextRetry'] != null) {
    print('  Estimated next retry: ${stats['estimatedNextRetry']}');
  }
}

void checkAllRetryStats() {
  final allStats = museController.getAllRetryStats();
  
  print('All retry statistics:');
  print('  Total devices with retries: ${allStats['totalDevicesWithRetries']}');
  
  final devices = allStats['devices'] as Map<String, dynamic>;
  devices.forEach((deviceId, stats) {
    print('  Device $deviceId: ${stats['totalAttempts']} attempts');
  });
}
```

### Get Scan Retry Status

```dart
void checkScanRetryStatus() {
  final scanStatus = museController.getScanRetryStatus();
  
  print('Scan retry status:');
  print('  Is retrying: ${scanStatus['isRetrying']}');
  print('  Current attempt: ${scanStatus['currentAttempt']}');
  print('  Max attempts: ${scanStatus['maxAttempts']}');
  print('  Remaining attempts: ${scanStatus['remainingAttempts']}');
  print('  Status: ${scanStatus['status']}');
}
```

### Handle Platform Exceptions

```dart
Future<void> safeSDKOperation() async {
  try {
    final bool success = await museController.initialize();
    // Handle success
  } on PlatformException catch (e) {
    print('Platform error: ${e.message}');
    print('Error code: ${e.code}');
    print('Error details: ${e.details}');
  } catch (e) {
    print('Unexpected error: $e');
  }
}
```

## Best Practices

### 1. Always Initialize SDK First

```dart
Future<void> setupMuseSDK() async {
  // Step 1: Initialize SDK
  final bool initialized = await museController.initialize();
  if (!initialized) {
    print('SDK initialization failed or permissions required');
    return;
  }
  
  // Step 2: Set up listeners
  setupDeviceDiscoveryListener();
  setupConnectionStatusListener();
  setupSignalStateListener();
  setupErrorListener();
  
  // Step 3: Start scanning
  await museController.startScan();
}
```

### 2. Use MuseController for UI Components

```dart
// Recommended: Use MuseController for UI
final museController = MuseController.createDefault();

// Only use MusePlatformChannel for advanced/custom implementations
final museChannel = MusePlatformChannel();
```

### 3. Handle Connection States with Reactive Streams

```dart
void setupReactiveUI() {
  // Listen to device list changes
  museController.devices$.listen((devices) {
    // Update device list UI
    updateDeviceListUI(devices);
  });
  
  // Listen to status changes
  museController.status$.listen((status) {
    // Update status UI
    updateStatusUI(status);
  });
  
  // Listen to signal states
  museController.signals$.listen((signals) {
    // Update signal control UI
    updateSignalControlUI(signals);
  });
}
```

### 4. Check Signal Support Before Starting

```dart
Future<void> startSignalSafely(String deviceId, String signalType) async {
  if (!museController.canStartSignal(deviceId, signalType)) {
    final error = museController.getUnsupportedSignalError(deviceId, signalType);
    print('Cannot start $signalType: $error');
    return;
  }
  
  // Start the signal
  switch (signalType) {
    case 'eeg':
      await museController.startEeg(deviceId);
      break;
    case 'ppg':
      await museController.startPpg(deviceId);
      break;
    case 'optics':
      await museController.startFnir(deviceId);
      break;
  }
}
```

### 5. Use Preset Management

```dart
Future<void> setupDevicePreset(String deviceId) async {
  // Get available presets
  final presets = await museController.getSupportedPresets(deviceId);
  
  // Find a preset that supports the signals you need
  final eegPreset = presets.firstWhere(
    (preset) => preset.supportsEeg && preset.supportsPpg,
    orElse: () => presets.first,
  );
  
  // Set the preset
  await museController.setPreset(deviceId, eegPreset.name);
  
  // Update preset info
  await museController.fetchPresetInfo(deviceId);
}
```

### 6. Handle Errors Gracefully

```dart
void setupErrorHandling() {
  museController.errorMessage$.listen((errorMessage) {
    if (errorMessage != null) {
      // Show user-friendly error message
      showErrorDialog(errorMessage);
    }
  });
  
  museController.retryAttempts$.listen((attempt) {
    // Show retry progress
    showRetryProgress(attempt);
  });
}
```

### 7. Clean Up Resources

```dart
Future<void> cleanup() async {
  // Dispose the controller
  await museController.dispose();
}
```

## Complete Example

Here's a complete example that demonstrates the full workflow using MuseController:

```dart
import 'package:flutter/material.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/models/muse_device.dart';
import 'package:muse_app/models/device_signal_state.dart';
import 'package:muse_app/models/preset_option.dart';

class MuseSDKExample extends StatefulWidget {
  @override
  _MuseSDKExampleState createState() => _MuseSDKExampleState();
}

class _MuseSDKExampleState extends State<MuseSDKExample> {
  final MuseController _museController = MuseController.createDefault();
  bool _isInitialized = false;
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';
  String? _connectedDeviceId;
  Map<String, DeviceSignalState> _deviceSignals = {};

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    // Device discovery
    _museController.devices$.listen((devices) {
      setState(() {
        _devices = devices;
      });
    });

    // Status updates
    _museController.status$.listen((status) {
      setState(() {
        _status = status;
      });
    });

    // Device signal states
    _museController.signals$.listen((signals) {
      setState(() {
        _deviceSignals = signals;
      });
    });

    // Error handling
    _museController.errorMessage$.listen((errorMessage) {
      if (errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    });

    // Retry attempts
    _museController.retryAttempts$.listen((attempt) {
      print('Retry attempt ${attempt.attemptNumber} for device ${attempt.deviceId}');
    });
  }

  Future<void> _initializeSDK() async {
    setState(() {
      _status = 'Initializing...';
    });

    final bool success = await _museController.initialize();
    
    setState(() {
      _isInitialized = success;
      _status = success ? 'SDK Initialized' : 'Waiting for permissions...';
    });
  }

  Future<void> _toggleScan() async {
    if (!_isInitialized) return;

    if (_museController.isScanning) {
      await _museController.stopScan();
    } else {
      await _museController.startScan();
    }
  }

  Future<void> _connectDevice(MuseDevice device) async {
    await _museController.connect(device.id);
  }

  Future<void> _disconnectDevice() async {
    if (_connectedDeviceId != null) {
      await _museController.disconnect(_connectedDeviceId!);
    }
  }

  Future<void> _startEegSignal(String deviceId) async {
    final success = await _museController.startEeg(deviceId);
    if (!success) {
      final error = _museController.getUnsupportedSignalError(deviceId, 'eeg');
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    }
  }

  Future<void> _setPreset(String deviceId, String presetName) async {
    await _museController.setPreset(deviceId, presetName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Muse SDK Example')),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // SDK Controls
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text('SDK Status: $_status'),
                    SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isInitialized ? null : _initializeSDK,
                      child: Text(_isInitialized ? 'SDK Initialized' : 'Initialize SDK'),
                    ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 16),
            
            // Scan Controls
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    ElevatedButton(
                      onPressed: _isInitialized ? _toggleScan : null,
                      child: Text(_museController.isScanning ? 'Stop Scan' : 'Start Scan'),
                    ),
                    SizedBox(height: 8),
                    Text('Found ${_devices.length} devices'),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 16),
            
            // Device List
            Expanded(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Discovered Devices:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Expanded(
                        child: ListView.builder(
                          itemCount: _devices.length,
                          itemBuilder: (context, index) {
                            final device = _devices[index];
                            final signalState = _deviceSignals[device.id];
                            
                            return Card(
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ListTile(
                                      title: Text(device.name),
                                      subtitle: Text('${device.id} - ${device.connectionState}'),
                                      trailing: device.isConnected
                                          ? ElevatedButton(
                                              onPressed: _disconnectDevice,
                                              child: Text('Disconnect'),
                                            )
                                          : ElevatedButton(
                                              onPressed: () => _connectDevice(device),
                                              child: Text('Connect'),
                                            ),
                                    ),
                                    
                                    if (device.isConnected && signalState != null) ...[
                                      Divider(),
                                      Text('Signal Controls:', style: TextStyle(fontWeight: FontWeight.bold)),
                                      SizedBox(height: 8),
                                      
                                      // Signal support indicators
                                      Row(
                                        children: [
                                          Chip(
                                            label: Text('EEG: ${signalState.supportsEeg ? '✓' : '✗'}'),
                                            backgroundColor: signalState.supportsEeg ? Colors.green : Colors.red,
                                          ),
                                          SizedBox(width: 8),
                                          Chip(
                                            label: Text('PPG: ${signalState.supportsPpg ? '✓' : '✗'}'),
                                            backgroundColor: signalState.supportsPpg ? Colors.green : Colors.red,
                                          ),
                                          SizedBox(width: 8),
                                          Chip(
                                            label: Text('fNIR: ${signalState.supportsOptics ? '✓' : '✗'}'),
                                            backgroundColor: signalState.supportsOptics ? Colors.green : Colors.red,
                                          ),
                                        ],
                                      ),
                                      
                                      SizedBox(height: 8),
                                      
                                      // Signal controls
                                      Row(
                                        children: [
                                          ElevatedButton(
                                            onPressed: signalState.supportsEeg 
                                                ? () => _startEegSignal(device.id)
                                                : null,
                                            child: Text('Start EEG'),
                                          ),
                                          SizedBox(width: 8),
                                          Text('Packets: ${signalState.eegCount}'),
                                        ],
                                      ),
                                      
                                      SizedBox(height: 8),
                                      
                                      // Preset controls
                                      if (signalState.availablePresets.isNotEmpty) ...[
                                        Text('Current Preset: ${signalState.currentPreset ?? 'None'}'),
                                        SizedBox(height: 4),
                                        Wrap(
                                          children: signalState.availablePresets.map((preset) {
                                            return Padding(
                                              padding: EdgeInsets.only(right: 8.0),
                                              child: ElevatedButton(
                                                onPressed: () => _setPreset(device.id, preset.name),
                                                child: Text(preset.name),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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

This tutorial covers the essential operations for using the Muse SDK Dart API:

1. **SDK Initialization**: Initialize the SDK and handle permissions using MuseController
2. **Device Scanning**: Start/stop scanning and listen for device discovery with reactive streams
3. **Device Connection**: Connect/disconnect devices with automatic retry management
4. **Preset Management**: Configure device presets and check signal support
5. **Signal Control**: Start/stop EEG, PPG, and fNIR signals with validation
6. **Quality Measurements**: Monitor electrode contact, signal quality, and artifacts
7. **EEG-Derived Data**: Access band powers, HSI precision, and other derived metrics
8. **Error Handling**: Handle errors with user-friendly messages and retry statistics
9. **Best Practices**: Follow recommended patterns for robust applications

### Key Architecture Benefits

**MuseController (Recommended for UI)**:
- Stateful application management with reactive streams
- User-friendly error messages with recovery suggestions
- Automatic reconnection with exponential backoff
- Per-device signal state tracking and validation
- Preset management and signal support checking

**MusePlatformChannel (For Advanced Usage)**:
- Direct platform channel communication
- Raw data streams from native side
- Technical error messages
- Stateless operations

The Muse SDK Dart API provides a clean, reactive interface for building Muse EEG applications in Flutter. By using MuseController for UI components and following these patterns and best practices, you can create reliable applications that effectively communicate with Muse devices.

