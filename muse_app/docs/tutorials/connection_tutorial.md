# Muse SDK Connection Process Tutorial

This tutorial provides a concise guide to the complete connection process from SDK initialization through successful device connection.

## Overview

The Muse SDK connection process follows a three-stage flow: **Initialize SDK** → **Scan Devices** → **Connect Device**. Each stage involves UI interactions, controller methods, platform channel calls, and native SDK operations, with real-time status updates flowing back through reactive streams.

### Connection Process Flow

```
User Clicks "Initialize SDK"
    ↓
main.dart::_initializeSDK()
    ↓
MuseController::initialize()
    ↓
MusePlatformChannel::initializeSDK()
    ↓
Native: MethodChannel.invokeMethod('initializeSDK')
    ↓
[Native SDK initialization]
    ↓
[Returns success/failure to Flutter]

User Clicks "Scan Devices" 
    ↓
main.dart::_toggleScan()
    ↓
MuseController::startScan()
    ↓
MusePlatformChannel::startDeviceScan()
    ↓
Native: MethodChannel.invokeMethod('startDeviceScan')
    ↓
[Native Bluetooth scan starts]
    ↓
[Native sends deviceDiscovery events via EventChannel]
    ↓
MusePlatformChannel::_sharedEvents (EventChannel stream)
    ↓
MuseController::_handleEvent() → _handleDeviceDiscovery()
    ↓
MuseController::_devicesController.add(_devices)
    ↓
main.dart::_setupControllerSubscriptions() → devices$.listen()
    ↓
[UI updates with discovered devices]

User Sees Device & Clicks "Connect"
    ↓
main.dart::_connectDevice(device)
    ↓
MuseController::connect(deviceId)
    ↓
MuseController::_updateDeviceConnectionState(deviceId, 'CONNECTING')
    ↓
MusePlatformChannel::connectDevice(deviceId)
    ↓
Native: MethodChannel.invokeMethod('connectDevice', {'deviceId': deviceId})
    ↓
[Native connection process]
    ↓
[Native sends connectionStatus events via EventChannel]
    ↓
MusePlatformChannel::_sharedEvents (EventChannel stream)
    ↓
MuseController::_handleEvent() → _handleConnectionStatus()
    ↓
MuseController::_updateDeviceConnectionState(deviceId, 'CONNECTED')
    ↓
MuseController::_ensureDeviceSignalState(deviceId)
    ↓
MuseController::_ensureDeviceSubscriptions(deviceId)
    ↓
MuseController::_devicesController.add(_devices)
    ↓
main.dart::_setupControllerSubscriptions() → devices$.listen()
    ↓
[UI shows device as CONNECTED]
```

## Table of Contents

1. [Stage 1: SDK Initialization](#stage-1-sdk-initialization)
2. [Stage 2: Device Scanning](#stage-2-device-scanning)
3. [Stage 3: Device Connection](#stage-3-device-connection)

## Stage 1: SDK Initialization

**Purpose**: Initialize the native Muse SDK and handle Bluetooth permissions.

**Process**: UI button click → Controller method → Platform channel → Native SDK initialization → Status update via streams.

```dart
// UI Button Handler (main.dart:719)
Future<void> _initializeSDK() async {
  final bool success = await _controller.initialize();
  if (mounted) {
    setState(() {
      _isInitialized = success;
    });
  }
}

// Controller Method (muse_controller.dart:149)
Future<bool> initialize() async {
  _log.info('Initializing Muse SDK...');
  _updateStatus('Initializing...');
  
  final bool success = await _channel.initializeSDK();
  
  if (!success) {
    _updateStatus('Waiting for permissions...');
    return false;
  }
  
  _isInitialized = success;
  _updateStatus(success ? 'SDK Initialized' : 'Initialization Failed');
  return success;
}

// Platform Channel (muse_platform_channel.dart:179)
Future<bool> initializeSDK() async {
  try {
    final dynamic result = await _methodChannel.invokeMethod('initializeSDK');
    return result is bool ? result : false;
  } on PlatformException catch (e) {
    _log.platformResponse('initializeSDK', e.message, false);
    return false;
  }
}
```

## Stage 2: Device Scanning

**Purpose**: Discover nearby Muse devices via Bluetooth scanning.

**Process**: UI button click → Controller method → Platform channel → Native Bluetooth scan → Device discovery events via EventChannel → UI updates.

```dart
// UI Button Handler (main.dart:474)
Future<void> _toggleScan() async {
  if (_controller.isScanning) {
    await _controller.stopScan();
  } else {
    await _controller.startScan();
  }
}

// Controller Method (muse_controller.dart:177)
Future<void> startScan() async {
  if (!_isInitialized) {
    _handleError('Please initialize SDK first', isRecoverable: false);
    return;
  }
  
  try {
    _log.info('Starting device scan...');
    await _channel.startDeviceScan();
  } catch (e) {
    _handleError('Scan operation failed: $e');
  }
}

// Event Handling (muse_controller.dart:1035)
void _handleDeviceDiscovery(Map<String, dynamic> event) {
  final devices = safeData['devices'] as List<dynamic>? ?? [];
  final scanActive = safeData['scanActive'] as bool? ?? false;
  
  _devices = devices.map((device) => MuseDevice.fromMap(device)).toList();
  _isScanning = scanActive;
  
  // Emit updated devices to UI
  _devicesController.add(_devices);
}
```

## Stage 3: Device Connection

**Purpose**: Establish connection to a specific Muse device and set up signal state management.

**Process**: UI button click → Controller method → Platform channel → Native connection → Connection status events → Device state updates → Signal subscriptions.

```dart
// UI Button Handler (main.dart:483)
Future<void> _connectDevice(MuseDevice device) async {
  await _controller.connect(device.id);
}

// Controller Method (muse_controller.dart:221)
Future<void> connect(String deviceId) async {
  try {
    _log.info('Initiating connection to device: $deviceId');
    
    // Update device state immediately to show connecting
    _updateDeviceConnectionState(deviceId, 'CONNECTING');
    _updateStatus('Connecting to device...');
    
    await _channel.connectDevice(deviceId);
    
    // Note: Don't update state here - wait for connection status event
  } catch (e) {
    _log.error('Connection failed for device $deviceId: $e');
    _startAutoReconnect(deviceId);
    _updateDeviceConnectionState(deviceId, 'DISCONNECTED');
    _handleError('Connection failed: $e');
  }
}

// Connection Status Handling (muse_controller.dart:1122)
void _handleConnectionStatus(Map<String, dynamic> event) {
  final deviceId = safeData['id'] as String;
  final connectionState = safeData['connectionState'] as String;
  
  _updateDeviceConnectionState(deviceId, connectionState);
  
  if (connectionState == 'CONNECTED') {
    _updateStatus('Connected to ${device.name}');
    _stopAutoReconnect(deviceId);
    _ensureDeviceSignalState(deviceId);
    _ensureDeviceSubscriptions(deviceId);
  }
}
```

## Summary

This tutorial covers the essential connection process for the Muse SDK Dart API:

1. **SDK Initialization**: Initialize the SDK and handle Bluetooth permissions
2. **Device Scanning**: Start/stop scanning and listen for device discovery with reactive streams  
3. **Device Connection**: Connect/disconnect devices with automatic retry management

### Key Architecture Benefits

**MuseController (Recommended for UI)**:
- Stateful application management with reactive streams
- User-friendly error messages with recovery suggestions
- Automatic reconnection with exponential backoff
- Per-device signal state tracking and validation

**MusePlatformChannel (For Advanced Usage)**:
- Direct platform channel communication
- Raw data streams from native side
- Technical error messages
- Stateless operations

The Muse SDK Dart API provides a clean, reactive interface for building Muse EEG applications in Flutter. By using MuseController for UI components and following the connection flow outlined above, you can create reliable applications that effectively communicate with Muse devices.

