# Lib Directory

This directory contains the main Dart source code for the Muse App Flutter application.

## Overview

The `lib/` directory is the core of the Flutter application, containing all the Dart code that defines the app's functionality, UI, business logic, and data models.

## Directory Structure

```
lib/
├── main.dart                    # Application entry point and Muse EEG app UI
├── models/                      # Data models and classes
│   ├── muse_device.dart        # Muse device representation
│   ├── muse_data.dart          # EEG data structure
│   ├── device_info.dart        # Comprehensive device information
│   └── muse_status.dart        # Connection status management
├── services/                    # Business logic and external service integrations
│   └── muse_platform_channel.dart  # Platform channel service for native communication
└── README.md                    # This file
```

## Contents

### `main.dart`
- **Purpose**: Application entry point and main Muse EEG app interface
- **Contents**: 
  - `main()` function that initializes the app
  - `MyApp` widget (root StatelessWidget with Material Design theme)
  - `MyHomePage` widget (main StatefulWidget with Muse SDK integration)
  - Platform channel integration with real-time event listeners
  - UI for SDK initialization, device scanning, and device list display
- **Status**: Complete Muse EEG app with platform channel integration

### `models/`
- **Purpose**: Data models, entities, and data transfer objects
- **Contents**: 
  - **MuseDevice**: Complete device representation with ID, name, address, connection status, RSSI, and metadata
  - **MuseData**: EEG data structure supporting 4-channel data, accelerometer, battery level, and artifact detection
  - **DeviceInfo**: Comprehensive device information including firmware, configuration, battery, and channel details
  - **MuseStatus**: Connection state management with device information and error handling
  - All models include comprehensive serialization methods (`fromMap`, `toMap`)

### `services/`
- **Purpose**: Business logic, external API integrations, and utility services
- **Contents**: 
  - **MusePlatformChannel**: Complete platform channel service for native Muse SDK communication
  - **MethodChannel**: All Muse SDK commands (initializeSDK, scanDevices, connectDevice, etc.)
  - **EventChannel**: Real-time data streaming (device discovery, connection status, EEG/PPG/FNIR data, errors)
  - Singleton pattern for easy access across the app

## Device Information API

### Quick Start

The `MusePlatformChannel` provides comprehensive device information through two main methods:

```dart
import 'package:muse_app/services/muse_platform_channel.dart';

final museChannel = MusePlatformChannel();

// Get info for a specific device
final deviceInfo = await museChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');

// Get info for all known devices
final allDevices = await museChannel.getAllDeviceInfo();
```

### DeviceInfo Model

The `DeviceInfo` model provides comprehensive information about Muse devices:

```dart
class DeviceInfo {
  final String deviceId;           // MAC address (e.g., "AA:BB:CC:DD:EE:FF")
  final String name;               // Device name (e.g., "Muse-1234")
  final String model;              // Device model (e.g., "MU_02", "MU_06")
  final String family;             // Device family (e.g., "Muse 2", "Muse 2 Gen 3")
  final String connectionState;    // Connection status ("CONNECTED", "DISCONNECTED", etc.)
  final String? serialNumber;      // Device serial number (if available)
  final double? samplingFrequencyHz; // EEG sampling rate in Hz (if available)
  final double? gain;              // AFE gain setting (if available)
  final String? firmwareVersion;   // Firmware version (if available)
  final String? firmwareBuild;     // Firmware build number (if available)
  final String? firmwareType;      // Firmware type (if available)
  final double? batteryPercent;    // Battery level 0-100% (if available)
  final List<String> eegChannels;  // Available EEG channels (e.g., ["EEG1", "EEG2", "EEG3", "EEG4", "AUX_LEFT", "AUX_RIGHT"])
}
```

### Example JSON Response

When calling `getDeviceInfo()`, the native layer returns a map that gets converted to a `DeviceInfo` object:

```json
{
  "deviceId": "AA:BB:CC:DD:EE:FF",
  "name": "Muse-1234",
  "model": "MU_02",
  "family": "Muse 2",
  "connectionState": "CONNECTED",
  "serialNumber": "SN123456789",
  "samplingFrequencyHz": 256.0,
  "gain": 1.0,
  "firmwareVersion": "1.2.3",
  "firmwareBuild": "456",
  "firmwareType": "RELEASE",
  "batteryPercent": 85.5,
  "eegChannels": ["EEG1", "EEG2", "EEG3", "EEG4", "AUX_LEFT", "AUX_RIGHT"]
}
```

### Usage Examples

#### Get Device Info for Specific Device
```dart
try {
  final deviceInfo = await museChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');
  if (deviceInfo != null) {
    print('Device: ${deviceInfo.name}');
    print('Model: ${deviceInfo.family}');
    print('Battery: ${deviceInfo.batteryPercent?.toStringAsFixed(1)}%');
    print('Channels: ${deviceInfo.eegChannels.join(', ')}');
  }
} catch (e) {
  print('Error getting device info: $e');
}
```

#### Get Info for All Devices
```dart
try {
  final allDevices = await museChannel.getAllDeviceInfo();
  for (final device in allDevices) {
    print('${device.name} (${device.deviceId}): ${device.connectionState}');
  }
} catch (e) {
  print('Error getting all device info: $e');
}
```

#### Handle Optional Fields
```dart
final deviceInfo = await museChannel.getDeviceInfo(deviceId);
if (deviceInfo != null) {
  // Required fields are always present
  print('Device: ${deviceInfo.name}');
  
  // Optional fields may be null
  if (deviceInfo.batteryPercent != null) {
    print('Battery: ${deviceInfo.batteryPercent}%');
  } else {
    print('Battery level unavailable');
  }
  
  if (deviceInfo.firmwareVersion != null) {
    print('Firmware: ${deviceInfo.firmwareVersion}');
  } else {
    print('Firmware info unavailable');
  }
}
```

## Technical Architecture

### Platform Channel Design
- **Channel Names**: `muse_methods` (commands), `muse_events` (data streaming)
- **Communication Pattern**: Flutter ↔ Platform Channels ↔ Native Muse SDK
- **Data Flow**: Commands sent via MethodChannel, real-time data via EventChannel

### Event Streaming
- **Device Discovery**: Real-time updates for new devices found during scanning
- **Connection Status**: Live connection state changes and device information
- **EEG Data**: Continuous 256 Hz EEG sensor data streaming
- **PPG Data**: IR/RED/AMBIENT channels with optional microamps conversion
- **FNIR (Optics) Data**: OPTICS channel set as provided by device
- **Error Events**: Real-time error notifications and status updates

### Per-signal Controls (Dart API)
- Start/stop per signal (per device optional):
  - `startEeg([deviceId])` / `stopEeg([deviceId])`
  - `startPpg([deviceId])` / `stopPpg([deviceId])`
  - `startFnir([deviceId])` / `stopFnir([deviceId])`
- Streams filtered from unified `dataPacket` events:
  - `eegStream` (type `EEG`)
  - `ppgStream` (type `PPG`)
  - `fnirStream` (type `OPTICS`)

## Last Updated

- **Date**: Phase 6 Implementation Complete
- **Version**: 6.0.0
- **Status**: Device Information API fully implemented with comprehensive documentation
