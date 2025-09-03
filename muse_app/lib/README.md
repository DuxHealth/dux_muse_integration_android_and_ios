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
│   ├── device_signal_state.dart # Device signal state and capabilities
│   └── muse_status.dart        # Connection status management
├── controllers/                 # Application controllers and facades
│   └── muse_controller.dart     # Main controller facade for Muse SDK operations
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
  - **DeviceSignalState**: Device signal state and capabilities tracking (active signals, packet counts, preset support)
  - **MuseStatus**: Connection state management with device information and error handling
  - All models include comprehensive serialization methods (`fromMap`, `toMap`)

### `controllers/`
- **Purpose**: Application controllers and facades that orchestrate business logic
- **Contents**: 
  - **MuseController**: Main facade for Muse SDK operations, providing reactive streams and commands
  - **Public API**: `initialize()`, `startScan()`, `stopScan()`, `connect()`, `disconnect()`
  - **Signal Control**: `startEeg()`, `stopEeg()`, `startPpg()`, `stopPpg()`, `startFnir()`, `stopFnir()`
  - **Quality Measurements**: `startEegQuality()`, `stopEegQuality()`, `startPpgQuality()`, `stopPpgQuality()`, `startFnirQuality()`, `stopFnirQuality()`
  - **Artifacts & EEG-Derived**: `startArtifacts()`, `stopArtifacts()`, `startHsiPrecision()`, `startBandPowers()`, `startEegDerived()`
  - **Preset Management**: `getSupportedPresets()`, `getCurrentPreset()`, `setPreset()`, `fetchPresetInfo()`
  - **Signal Validation**: `canStartSignal()`, `getUnsupportedSignalError()` for preset-based signal support checking
  - **Reactive Streams**: `devices$`, `status$`, `errorMessage$`, `signals$`, `retryAttempts$`
  - **Retry Management**: `getScanRetryStatus()`, `getDeviceRetryStats()`, `getAllRetryStats()` for retry status information
  - **Event Orchestration**: Handles platform events, auto-reconnect, error recovery, and state management
  - **Integration**: `main.dart` now uses `MuseController` for all operations (discovery, connection, signals, presets, retry)
  - **Complete Separation**: All signal control and retry logic moved to controller, UI only handles presentation
  - **Retry Integration**: Uses `ConnectionRetryManager` for sophisticated auto-reconnect with exponential backoff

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

## EEG Channel Format and AUX Support

### Channel Naming Convention

The Muse SDK uses standardized channel names that are consistent across all device models:

- **EEG Channels**: `EEG1`, `EEG2`, `EEG3`, `EEG4`
- **AUX Channels**: `AUX_LEFT`, `AUX_RIGHT`, `AUX1`, `AUX2`, `AUX3`, `AUX4`

#### Historical Context: Anatomical vs SDK Names

**Note**: The old anatomical channel names (TP9, AF7, AF8, TP10) are **deprecated** and should not be used in new code. These names were historically used in some documentation but are not part of the official Muse SDK.

**Old Names (Deprecated)**:
- TP9 → **EEG1** (Left ear reference)
- AF7 → **EEG2** (Left forehead)
- AF8 → **EEG3** (Right forehead)  
- TP10 → **EEG4** (Right ear reference)

**New Names (Current)**:
- **EEG1** - Left ear reference (TP9 equivalent)
- **EEG2** - Left forehead (AF7 equivalent)
- **EEG3** - Right forehead (AF8 equivalent)
- **EEG4** - Right ear reference (TP10 equivalent)

### Dynamic Channel Data Format

The `MuseData` model now supports a flexible, channel-agnostic approach that can handle varying numbers of EEG and AUX channels:

#### New Channels Map Format (Recommended)

```dart
class MuseData {
  final Map<String, double>? channels; // Named channels including EEG and AUX when available
  
  // Get EEG data only (4 channels)
  List<double> get eegDataList => getChannelList(includeAux: false);
  
  // Get all channels (EEG + AUX)
  List<double> get allChannelsList => getChannelList(includeAux: true);
  
  // Get specific channel types
  Map<String, double> get auxChannels; // Only AUX channels
  List<String> get channelNames;       // All available channel names
  bool get hasAuxChannels;             // Check if AUX channels are available
}
```

#### Example Data Structure

```json
{
  "timestamp": 1640995200000,
  "channels": {
    "EEG1": 12.34,
    "EEG2": 23.45,
    "EEG3": 34.56,
    "EEG4": 45.67,
    "AUX_LEFT": 56.78,
    "AUX_RIGHT": 67.89
  }
}
```

#### Legacy Support (Backward Compatible)

The old `eegData` list format is still supported for backward compatibility:

```dart
class MuseData {
  final List<double>? eegData; // Legacy: 4 channels [EEG1, EEG2, EEG3, EEG4]
  
  // Both formats work together
  MuseData({
    required this.timestamp,
    this.eegData,      // Legacy format
    this.channels,     // New format
    // ... other fields
  });
}
```

### AUX Channel Availability by Device Model

Different Muse device models support varying numbers of AUX channels:

#### Muse 2 Family (MU_02, MU_06)
- **EEG Channels**: 4 (EEG1, EEG2, EEG3, EEG4)
- **AUX Channels**: 2 (AUX_LEFT, AUX_RIGHT)
- **Total**: 6 channels

#### MuseS 2025 (MS_03)
- **EEG Channels**: 4 (EEG1, EEG2, EEG3, EEG4)
- **AUX Channels**: 4 (AUX1, AUX2, AUX3, AUX4)
- **Note**: AUX_LEFT maps to AUX1, AUX_RIGHT maps to AUX2
- **Total**: 8 channels

### Usage Examples

#### Working with Dynamic Channels

```dart
final museData = MuseData.fromMap(dataMap);

// Get EEG channels only (always 4 channels)
final eegValues = museData.eegDataList;
print('EEG1: ${eegValues[0]}'); // EEG1 value
print('EEG2: ${eegValues[1]}'); // EEG2 value
print('EEG3: ${eegValues[2]}'); // EEG3 value
print('EEG4: ${eegValues[3]}'); // EEG4 value

// Check if AUX channels are available
if (museData.hasAuxChannels) {
  print('AUX channels available: ${museData.auxChannels.keys.join(', ')}');
  
  // Get all channels (EEG + AUX)
  final allChannels = museData.allChannelsList;
  print('Total channels: ${allChannels.length}');
}

// Access specific channels by name
if (museData.channels != null) {
  final eeg1Value = museData.channels!['EEG1'];
  final auxLeftValue = museData.channels!['AUX_LEFT'];
  print('EEG1: $eeg1Value, AUX_LEFT: $auxLeftValue');
}
```

#### Device-Specific Channel Handling

```dart
final deviceInfo = await museChannel.getDeviceInfo(deviceId);
if (deviceInfo != null) {
  print('Available channels: ${deviceInfo.eegChannels.join(', ')}');
  
  // Handle different device models
  switch (deviceInfo.model) {
    case 'MS_03':
      print('MuseS 2025: Supports 8 channels (4 EEG + 4 AUX)');
      break;
    case 'MU_02':
    case 'MU_06':
      print('Muse 2: Supports 6 channels (4 EEG + 2 AUX)');
      break;
    default:
      print('Unknown model: ${deviceInfo.model}');
  }
}
```

### Migration Guide

#### From Old Anatomical Names

**Before (Deprecated)**:
```dart
// Old code using anatomical names
final tp9Value = eegData[0];  // TP9
final af7Value = eegData[1];  // AF7
final af8Value = eegData[2];  // AF8
final tp10Value = eegData[3]; // TP10
```

**After (Current)**:
```dart
// New code using SDK names
final eeg1Value = museData.channels?['EEG1'] ?? 0.0;  // EEG1 (was TP9)
final eeg2Value = museData.channels?['EEG2'] ?? 0.0;  // EEG2 (was AF7)
final eeg3Value = museData.channels?['EEG3'] ?? 0.0;  // EEG3 (was AF8)
final eeg4Value = museData.channels?['EEG4'] ?? 0.0;  // EEG4 (was TP10)

// Or use the getter methods
final eegValues = museData.eegDataList;
final eeg1Value = eegValues[0]; // EEG1
final eeg2Value = eegValues[1]; // EEG2
final eeg3Value = eegValues[2]; // EEG3
final eeg4Value = eegValues[3]; // EEG4
```

#### From Fixed Channel Lists

**Before**:
```dart
// Old code assuming fixed 4 channels
if (eegData.length == 4) {
  // Process 4 EEG channels
}
```

**After**:
```dart
// New code handling dynamic channels
final eegChannels = museData.eegDataList; // Always 4 EEG channels
final allChannels = museData.allChannelsList; // EEG + AUX (4-10 channels)

print('EEG channels: ${eegChannels.length}'); // Always 4
print('Total channels: ${allChannels.length}'); // 4-10 depending on device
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

- **Date**: Phase 6 Implementation Complete + EEG/AUX Channel Support
- **Version**: 6.1.0
- **Status**: Device Information API fully implemented with comprehensive documentation
- **New Features**: 
  - ✅ EEG/AUX channel support with dynamic channel handling
  - ✅ Channel naming standardization (EEG1-EEG4, AUX channels)
  - ✅ Backward compatibility with legacy eegData format
  - ✅ Device-specific AUX channel availability
  - ✅ Comprehensive migration guide from old anatomical names
