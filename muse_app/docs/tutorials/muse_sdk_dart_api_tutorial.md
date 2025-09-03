# Muse SDK Dart API Tutorial

This tutorial provides a comprehensive guide to using the Muse SDK Dart API layer for initializing the SDK, scanning for devices, and connecting to Muse EEG devices.

## Table of Contents

1. [Overview](#overview)
2. [Getting Started](#getting-started)
3. [SDK Initialization](#sdk-initialization)
4. [Device Scanning](#device-scanning)
5. [Device Connection](#device-connection)
6. [Real-time Data Streaming](#real-time-data-streaming)
7. [Error Handling](#error-handling)
8. [Best Practices](#best-practices)
9. [Complete Example](#complete-example)

## Overview

The Muse SDK Dart API provides a high-level interface for interacting with Muse EEG devices through Flutter's platform channels. The main entry point is the `MusePlatformChannel` class, which handles all communication with the native Muse SDK.

### Key Components

- **MusePlatformChannel**: Main API class for SDK operations
- **MuseDevice**: Device representation model
- **MuseData**: EEG data structure
- **MuseStatus**: Connection status management
- **Streams**: Real-time data and event streams

## Getting Started

### Import the Required Classes

```dart
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_device.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/muse_status.dart';
```

### Initialize the Platform Channel

```dart
// Get the singleton instance
final museChannel = MusePlatformChannel();
```

## SDK Initialization

Before performing any operations with Muse devices, you must initialize the SDK.

### Basic Initialization

```dart
Future<void> initializeSDK() async {
  try {
    final bool success = await museChannel.initializeSDK();
    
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
  final bool success = await museChannel.initializeSDK();
  
  if (!success) {
    print('Waiting for permissions...');
    // The native side will request permissions and re-initialize automatically
    // You can listen for connection status events to know when ready
  } else {
    print('SDK ready to use');
  }
}
```

## Device Scanning

Once the SDK is initialized, you can scan for available Muse devices.

### Start Device Scanning

```dart
Future<void> startScanning() async {
  try {
    final bool success = await museChannel.startDeviceScan();
    
    if (success) {
      print('Device scanning started');
    } else {
      print('Failed to start device scanning');
    }
  } catch (e) {
    print('Error starting scan: $e');
  }
}
```

### Stop Device Scanning

```dart
Future<void> stopScanning() async {
  try {
    final bool success = await museChannel.stopDeviceScan();
    
    if (success) {
      print('Device scanning stopped');
    } else {
      print('Failed to stop device scanning');
    }
  } catch (e) {
    print('Error stopping scan: $e');
  }
}
```

### Listen for Device Discovery Events

```dart
void setupDeviceDiscoveryListener() {
  museChannel.deviceDiscoveryStream.listen((MuseDevice device) {
    print('Discovered device: ${device.name} (${device.id})');
    print('Signal strength: ${device.rssi} dBm');
    print('Connection state: ${device.connectionState}');
  });
}
```

### Get Currently Discovered Devices

```dart
Future<void> getDiscoveredDevices() async {
  try {
    final List<MuseDevice> devices = await museChannel.scanDevices();
    
    print('Found ${devices.length} devices:');
    for (final device in devices) {
      print('- ${device.name} (${device.id}) - ${device.connectionState}');
    }
  } catch (e) {
    print('Error getting devices: $e');
  }
}
```

## Device Connection

### Connect to a Device

```dart
Future<void> connectToDevice(String deviceId) async {
  try {
    // Validate device ID format
    final validationError = museChannel.validateDeviceId(deviceId);
    if (validationError != null) {
      print('Invalid device ID: $validationError');
      return;
    }
    
    final bool success = await museChannel.connectDevice(deviceId);
    
    if (success) {
      print('Connection initiated for device: $deviceId');
    } else {
      print('Failed to initiate connection');
    }
  } catch (e) {
    print('Error connecting to device: $e');
  }
}
```

### Listen for Connection Status Changes

```dart
void setupConnectionStatusListener() {
  museChannel.connectionStatusStream.listen((MuseStatus status) {
    print('Connection status changed:');
    print('  Device: ${status.deviceName} (${status.deviceId})');
    print('  State: ${status.connectionState}');
    print('  Timestamp: ${status.timestamp}');
    
    if (status.errorMessage != null) {
      print('  Error: ${status.errorMessage}');
    }
    
    // Handle different connection states
    switch (status.connectionState) {
      case MuseConnectionState.connecting:
        print('Device is connecting...');
        break;
      case MuseConnectionState.connected:
        print('Device connected successfully!');
        break;
      case MuseConnectionState.streaming:
        print('Device is streaming data!');
        break;
      case MuseConnectionState.disconnected:
        print('Device disconnected');
        break;
      case MuseConnectionState.error:
        print('Connection error occurred');
        break;
    }
  });
}
```

### Disconnect from a Device

```dart
Future<void> disconnectDevice(String deviceId) async {
  try {
    final bool success = await museChannel.disconnectDevice(deviceId);
    
    if (success) {
      print('Disconnection initiated for device: $deviceId');
    } else {
      print('Failed to initiate disconnection');
    }
  } catch (e) {
    print('Error disconnecting device: $e');
  }
}
```

## Real-time Data Streaming

### Start Data Streaming

```dart
Future<void> startDataStream(String deviceId) async {
  try {
    final bool success = await museChannel.startDataStream(deviceId);
    
    if (success) {
      print('Data streaming started for device: $deviceId');
    } else {
      print('Failed to start data streaming');
    }
  } catch (e) {
    print('Error starting data stream: $e');
  }
}
```

### Listen for EEG Data

```dart
void setupEEGDataListener() {
  museChannel.eegDataStream.listen((MuseData eegData) {
    print('EEG Data received:');
    print('  Timestamp: ${eegData.timestamp}');
    
    // Access EEG data using the new channels format
    if (eegData.channels != null) {
      final eeg1 = eegData.channels!['EEG1'] ?? 0.0;
      final eeg2 = eegData.channels!['EEG2'] ?? 0.0;
      final eeg3 = eegData.channels!['EEG3'] ?? 0.0;
      final eeg4 = eegData.channels!['EEG4'] ?? 0.0;
      
      print('  EEG1: $eeg1, EEG2: $eeg2, EEG3: $eeg3, EEG4: $eeg4');
    }
    
    // Or use the convenience getter
    final eegValues = eegData.eegDataList;
    print('  EEG Values: $eegValues');
  });
}
```

### Listen for Device-Specific Data

```dart
void setupDeviceSpecificDataListener(String deviceId) {
  // Listen for EEG data from a specific device
  museChannel.eegStreamFor(deviceId).listen((data) {
    print('EEG data from $deviceId: ${data['payload']}');
  });
  
  // Listen for PPG data from a specific device
  museChannel.ppgStreamFor(deviceId).listen((data) {
    print('PPG data from $deviceId: ${data['payload']}');
  });
  
  // Listen for fNIRS/Optics data from a specific device
  museChannel.fnirStreamFor(deviceId).listen((data) {
    print('fNIRS data from $deviceId: ${data['payload']}');
  });
}
```

### Listen for Quality Data

```dart
void setupQualityDataListeners() {
  // EEG quality (electrode contact)
  museChannel.eegQualityStream.listen((qualityData) {
    print('EEG Quality: ${qualityData['payload']}');
  });
  
  // PPG quality
  museChannel.ppgQualityStream.listen((qualityData) {
    print('PPG Quality: ${qualityData['payload']}');
  });
  
  // Artifacts detection
  museChannel.artifactsStream.listen((artifactsData) {
    print('Artifacts: ${artifactsData['payload']}');
  });
  
  // Battery level
  museChannel.batteryStream.listen((batteryData) {
    print('Battery: ${batteryData['payload']}');
  });
}
```

## Error Handling

### Listen for Error Events

```dart
void setupErrorListener() {
  museChannel.errorStream.listen((errorEvent) {
    print('Error occurred:');
    print('  Type: ${errorEvent.type}');
    print('  Message: ${errorEvent.message}');
    print('  Device ID: ${errorEvent.deviceId}');
    print('  Timestamp: ${errorEvent.timestamp}');
    
    // Handle different error types
    switch (errorEvent.type) {
      case 'connectionError':
        print('Connection error - attempting recovery...');
        break;
      case 'scanError':
        print('Scan error - retrying scan...');
        break;
      case 'dataError':
        print('Data streaming error');
        break;
      default:
        print('Unknown error type: ${errorEvent.type}');
    }
  });
}
```

### Handle Platform Exceptions

```dart
Future<void> safeSDKOperation() async {
  try {
    final bool success = await museChannel.initializeSDK();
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
  final bool initialized = await museChannel.initializeSDK();
  if (!initialized) {
    print('SDK initialization failed or permissions required');
    return;
  }
  
  // Step 2: Set up listeners
  setupDeviceDiscoveryListener();
  setupConnectionStatusListener();
  setupEEGDataListener();
  setupErrorListener();
  
  // Step 3: Start scanning
  await museChannel.startDeviceScan();
}
```

### 2. Validate Device IDs

```dart
bool isValidDeviceId(String deviceId) {
  final validationError = museChannel.validateDeviceId(deviceId);
  return validationError == null;
}

void connectToValidatedDevice(String deviceId) {
  if (isValidDeviceId(deviceId)) {
    museChannel.connectDevice(deviceId);
  } else {
    print('Invalid device ID format');
  }
}
```

### 3. Handle Connection States Properly

```dart
void handleConnectionState(MuseConnectionState state, String deviceId) {
  switch (state) {
    case MuseConnectionState.connecting:
      // Show connecting UI
      break;
    case MuseConnectionState.connected:
      // Start data streaming
      museChannel.startDataStream(deviceId);
      break;
    case MuseConnectionState.streaming:
      // Data is flowing, update UI
      break;
    case MuseConnectionState.disconnected:
      // Clean up resources
      break;
    case MuseConnectionState.error:
      // Handle error, possibly retry
      break;
  }
}
```

### 4. Use Device-Specific Streams for Multiple Devices

```dart
void setupMultiDeviceSupport() {
  // Listen for all devices
  museChannel.deviceDiscoveryStream.listen((device) {
    if (device.isConnected) {
      // Set up device-specific listeners
      setupDeviceSpecificDataListener(device.id);
    }
  });
}
```

### 5. Clean Up Resources

```dart
void cleanup() {
  // Stop all data streaming
  museChannel.stopDataStream();
  
  // Stop device scanning
  museChannel.stopDeviceScan();
  
  // Disconnect all devices
  museChannel.disconnectDevice();
}
```

## Complete Example

Here's a complete example that demonstrates the full workflow:

```dart
import 'package:flutter/material.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_device.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/muse_status.dart';

class MuseSDKExample extends StatefulWidget {
  @override
  _MuseSDKExampleState createState() => _MuseSDKExampleState();
}

class _MuseSDKExampleState extends State<MuseSDKExample> {
  final MusePlatformChannel _museChannel = MusePlatformChannel();
  bool _isInitialized = false;
  bool _isScanning = false;
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';
  String? _connectedDeviceId;

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    // Device discovery
    _museChannel.deviceDiscoveryStream.listen((device) {
      setState(() {
        final existingIndex = _devices.indexWhere((d) => d.id == device.id);
        if (existingIndex >= 0) {
          _devices[existingIndex] = device;
        } else {
          _devices.add(device);
        }
      });
    });

    // Connection status
    _museChannel.connectionStatusStream.listen((status) {
      setState(() {
        _status = '${status.connectionState} - ${status.deviceName}';
        if (status.connectionState == MuseConnectionState.connected) {
          _connectedDeviceId = status.deviceId;
        } else if (status.connectionState == MuseConnectionState.disconnected) {
          _connectedDeviceId = null;
        }
      });
    });

    // EEG data
    _museChannel.eegDataStream.listen((eegData) {
      // Process EEG data
      final eegValues = eegData.eegDataList;
      print('EEG: $eegValues');
    });

    // Errors
    _museChannel.errorStream.listen((error) {
      setState(() {
        _status = 'Error: ${error.message}';
      });
    });
  }

  Future<void> _initializeSDK() async {
    setState(() {
      _status = 'Initializing...';
    });

    final bool success = await _museChannel.initializeSDK();
    
    setState(() {
      _isInitialized = success;
      _status = success ? 'SDK Initialized' : 'Waiting for permissions...';
    });
  }

  Future<void> _toggleScan() async {
    if (!_isInitialized) return;

    if (_isScanning) {
      await _museChannel.stopDeviceScan();
      setState(() {
        _isScanning = false;
        _status = 'Scan stopped';
      });
    } else {
      await _museChannel.startDeviceScan();
      setState(() {
        _isScanning = true;
        _status = 'Scanning for devices...';
      });
    }
  }

  Future<void> _connectDevice(MuseDevice device) async {
    setState(() {
      _status = 'Connecting to ${device.name}...';
    });

    await _museChannel.connectDevice(device.id);
  }

  Future<void> _disconnectDevice() async {
    if (_connectedDeviceId != null) {
      await _museChannel.disconnectDevice(_connectedDeviceId);
    }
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
                      child: Text(_isScanning ? 'Stop Scan' : 'Start Scan'),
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
                            return ListTile(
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
    _museChannel.stopDataStream();
    _museChannel.stopDeviceScan();
    _museChannel.disconnectDevice();
    super.dispose();
  }
}
```

## Summary

This tutorial covers the essential operations for using the Muse SDK Dart API:

1. **SDK Initialization**: Initialize the SDK and handle permissions
2. **Device Scanning**: Start/stop scanning and listen for device discovery
3. **Device Connection**: Connect/disconnect devices and monitor connection status
4. **Data Streaming**: Listen for real-time EEG, PPG, and fNIRS data
5. **Error Handling**: Handle errors and platform exceptions
6. **Best Practices**: Follow recommended patterns for robust applications

The Muse SDK Dart API provides a clean, stream-based interface for building Muse EEG applications in Flutter. By following these patterns and best practices, you can create reliable applications that effectively communicate with Muse devices.
