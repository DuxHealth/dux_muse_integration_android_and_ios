# Dart Application Layer Documentation

This directory contains the complete Dart/Flutter application layer that provides a clean, reactive API for interacting with Muse EEG devices. The architecture implements a sophisticated clean architecture pattern with clear separation of concerns, comprehensive error handling, and reactive state management.

## 🧠 Overview

The Dart layer serves as the primary interface for Flutter applications to interact with Muse EEG devices. It provides a high-level, UI-friendly API that abstracts the complexity of the native Muse SDK while maintaining full access to all device capabilities. The architecture emphasizes reactive programming, comprehensive error handling, and clean separation of concerns.

### Key Architectural Principles

- **🎯 Clean Architecture**: Clear separation between presentation, business logic, and data layers
- **🔄 Reactive Programming**: Stream-based reactive programming with comprehensive state management
- **🛡️ Error Resilience**: Robust error handling with automatic retry mechanisms and user-friendly messages
- **📱 UI-First Design**: Optimized for Flutter UI development with reactive streams and state management
- **🔧 Extensibility**: Modular design that supports easy extension and customization
- **📊 Performance**: Optimized for real-time data streaming and minimal memory footprint

## 📁 Directory Structure

```
lib/
├── main.dart                           # 🎨 Pure presentation layer - UI definition and user interactions
├── models/                             # 📊 Data models and entities
│   ├── muse_device.dart               # Device representation with connection state
│   ├── muse_data.dart                 # EEG data structure with channel support
│   ├── device_info.dart               # Comprehensive device information
│   ├── device_signal_state.dart       # Device signal state and capabilities
│   ├── muse_error_event.dart          # Error event model with recovery info
│   ├── muse_status.dart               # Connection status management
│   └── preset_option.dart             # Preset configuration model
├── controllers/                        # 🎮 Application controllers and facades
│   └── muse_controller.dart           # Main controller facade for all Muse SDK operations
├── services/                          # ⚙️ Business logic and external service integrations
│   ├── muse_platform_channel.dart     # Platform channel service for native communication
│   ├── logging_service.dart           # Centralized logging service
│   ├── connection_retry_manager.dart  # Auto-reconnect and retry logic
│   ├── connection_state_manager.dart  # Connection state management
│   ├── connection_error_handler.dart  # Error handling and recovery
│   └── preset_manager.dart            # Device preset management service
├── config/                            # ⚙️ Configuration and presets
│   └── presets_config.dart            # Device preset configurations
└── README.md                          # 📚 This documentation file
```

## 🏗️ Architecture Layers

### 1. Presentation Layer (`main.dart`)

The presentation layer contains only UI logic and user interactions, following the principle of clean architecture.

**Responsibilities:**
- **UI Definition**: Widget construction and layout management
- **User Interactions**: Button presses, form submissions, UI toggles
- **State Display**: Showing device lists, status messages, error notifications
- **Controller Integration**: Simple method calls to `MuseController.createDefault()`

**What's NOT in main.dart:**
- Business logic or error handling
- Direct platform channel usage
- Retry management or preset lifecycle
- Logging calls or data processing

### 2. Controller Layer (`controllers/`)

The controller layer provides a high-level facade that orchestrates business logic and manages application state.

**Key Component: MuseController**
- **Purpose**: UI-friendly controller that wraps `MusePlatformChannel`
- **Architecture**: Factory pattern with `MuseController.createDefault()`
- **State Management**: Reactive streams for real-time UI updates
- **Error Handling**: User-friendly error messages with recovery suggestions
- **Auto-Reconnection**: Sophisticated retry logic with exponential backoff

### 3. Service Layer (`services/`)

The service layer provides specialized functionality and handles external integrations.

**Key Services:**
- **MusePlatformChannel**: Low-level platform channel communication
- **ConnectionRetryManager**: Auto-reconnect with exponential backoff
- **ConnectionStateManager**: Connection state tracking and management
- **ConnectionErrorHandler**: Error handling and recovery strategies
- **LoggingService**: Centralized logging with structured output
- **PresetManager**: Device preset configuration and management


### 4. Model Layer (`models/`)

The model layer defines data structures and entities used throughout the application.

**Key Models:**
- **MuseDevice**: Complete device representation with connection state
- **MuseData**: EEG data structure with dynamic channel support
- **DeviceInfo**: Comprehensive device information and capabilities
- **DeviceSignalState**: Per-device signal state and capability tracking
- **MuseErrorEvent**: Error event model with recovery information
- **MuseStatus**: Connection status management with enum-based states
- **PresetOption**: Device preset configuration and signal support

## 🎯 Key Classes and Functions

### MuseController - The Main Facade

The `MuseController` is the primary interface for all Muse SDK operations. It provides a high-level, UI-friendly API that abstracts the complexity of the native SDK.

#### Core Operations
```dart
// SDK Management
Future<bool> initialize()                    // Initialize Muse SDK
Future<void> startScan()                     // Start device discovery
Future<void> stopScan()                      // Stop device discovery
Future<void> connect(String deviceId)        // Connect to device
Future<void> disconnect(String deviceId)     // Disconnect from device

// Factory Constructor
factory MuseController.createDefault()       // Create with default dependencies
```

#### Signal Control
```dart
// Primary Signals
Future<bool> startEeg(String deviceId)       // Start EEG signal acquisition
Future<void> stopEeg(String deviceId)        // Stop EEG signal acquisition
Future<bool> startPpg(String deviceId)       // Start PPG signal acquisition
Future<void> stopPpg(String deviceId)        // Stop PPG signal acquisition
Future<bool> startFnir(String deviceId)      // Start fNIRS signal acquisition
Future<void> stopFnir(String deviceId)       // Stop fNIRS signal acquisition

// Quality Measurements
Future<void> startEegQuality(String deviceId)    // Start EEG quality monitoring
Future<void> startPpgQuality(String deviceId)    // Start PPG quality monitoring
Future<void> startFnirQuality(String deviceId)   // Start fNIRS quality monitoring
```

#### Preset Management
```dart
Future<List<PresetOption>> getSupportedPresets(String deviceId)  // Get available presets
Future<String?> getCurrentPreset(String deviceId)               // Get current preset
Future<bool> setPreset(String deviceId, String presetName)      // Set device preset
bool canStartSignal(String deviceId, String signalType)         // Check signal support
```

#### Reactive Streams
```dart
Stream<List<MuseDevice>> get devices$           // Device discovery updates
Stream<String> get status$                      // Status messages
Stream<String?> get errorMessage$               // Error notifications
Stream<Map<String, DeviceSignalState>> get signals$  // Signal state updates
Stream<ConnectionRetryAttempt> get retryAttempts$    // Retry notifications
Stream<String> get scanStatus$                  // UI-ready scan status
```

### MusePlatformChannel - Low-Level Platform Bridge

The `MusePlatformChannel` provides direct access to the native platform channels for advanced usage scenarios.

#### Key Features
- **Singleton Pattern**: Single instance manages all platform communication
- **Method Channel**: Handles all Flutter-to-native method calls
- **Event Channel**: Streams real-time data from native to Flutter
- **Error Handling**: Comprehensive error handling with proper error codes
- **Type Safety**: Strongly typed method signatures and return values

#### Core Methods
```dart
// SDK Operations
Future<bool> initializeSDK()                   // Initialize native SDK
Future<void> startDeviceScan()                 // Start device scanning
Future<void> stopDeviceScan()                  // Stop device scanning

// Device Operations
Future<void> connectDevice(String deviceId)    // Connect to device
Future<void> disconnectDevice(String deviceId) // Disconnect from device

// Signal Operations
Future<void> startEeg(String deviceId)         // Start EEG streaming
Future<void> stopEeg(String deviceId)          // Stop EEG streaming
Future<void> startPpg(String deviceId)         // Start PPG streaming
Future<void> stopPpg(String deviceId)          // Stop PPG streaming
```

#### Data Streams
```dart
Stream<MuseDevice> get deviceDiscoveryStream   // Device discovery events
Stream<MuseStatus> get connectionStatusStream  // Connection status updates
Stream<MuseData> get eegStream                 // EEG data packets
Stream<MuseData> get ppgStream                 // PPG data packets
Stream<MuseData> get fnirStream                // fNIRS data packets
Stream<MuseErrorEvent> get errorStream         // Error events
```

### Data Models

#### MuseDevice
Complete device representation with connection state and metadata.

```dart
class MuseDevice {
  final String id;                    // Device MAC address
  final String name;                  // Device name
  final String address;               // Bluetooth address
  final String connectionState;       // Current connection state
  final int? rssi;                    // Signal strength
  final String? model;                // Device model
  final String? firmwareVersion;      // Firmware version
  final double? batteryLevel;         // Battery percentage
  final DateTime? connectionStartTime; // Connection start time
  final DateTime? lastConnectionTime;  // Last connection time
  
  bool get isConnected;               // Connection status check
}
```

#### MuseData
EEG data structure with dynamic channel support and derived data.

```dart
class MuseData {
  final int timestamp;                // Data timestamp
  final Map<String, double>? channels; // Named channel data
  final List<double>? eegData;        // Legacy EEG data format
  final List<double>? accelerometer;  // Accelerometer data
  final double? batteryLevel;         // Battery level
  final bool? hasArtifacts;           // Artifact detection
  
  // Channel access methods
  List<double> get eegDataList;       // EEG channels only
  List<double> get allChannelsList;   // All channels (EEG + AUX)
  Map<String, double> get auxChannels; // AUX channels only
  bool get hasAuxChannels;            // AUX channel availability
}
```

#### DeviceSignalState
Per-device signal state and capability tracking.

```dart
class DeviceSignalState {
  final String deviceId;              // Device identifier
  final bool isEegActive;             // EEG streaming status
  final bool isPpgActive;             // PPG streaming status
  final bool isFnirActive;            // fNIRS streaming status
  final int eegCount;                 // EEG packet count
  final int ppgCount;                 // PPG packet count
  final int fnirCount;                // fNIRS packet count
  final String? currentPreset;        // Current device preset
  final List<PresetOption> availablePresets; // Available presets
  final bool supportsEeg;             // EEG support check
  final bool supportsPpg;             // PPG support check
  final bool supportsOptics;          // fNIRS support check
  final bool isApplyingPreset;        // Preset application status
}
```

#### PresetOption
Device preset configuration with signal capability information.

```dart
class PresetOption {
  final String name;                  // Preset name
  final String description;           // Preset description
  final bool supportsEeg;             // EEG support
  final bool supportsPpg;             // PPG support
  final bool supportsOptics;          // fNIRS support
  final bool supportsThermistor;      // Thermistor support
  final bool supportsAccelerometer;   // Accelerometer support
  final bool supportsGyroscope;       // Gyroscope support
}
```

### Service Classes

#### ConnectionRetryManager
Sophisticated auto-reconnection with exponential backoff and retry logic.

```dart
class ConnectionRetryManager {
  // Retry configuration
  void configureRetry(String deviceId, int maxAttempts, Duration baseDelay);
  
  // Retry operations
  Future<bool> attemptConnection(String deviceId, String targetState);
  void recordRetryAttempt(String deviceId, String reason);
  
  // Status queries
  Map<String, dynamic> getRetryStats(String deviceId);
  bool canRetry(String deviceId);
  Duration? getNextRetryDelay(String deviceId);
}
```

#### ConnectionStateManager
Connection state tracking and management across the application.

```dart
class ConnectionStateManager {
  // State management
  void updateConnectionState(String deviceId, String state);
  String? getConnectionState(String deviceId);
  List<String> getConnectedDevices();
  
  // State queries
  bool isDeviceConnected(String deviceId);
  bool hasConnectedDevices();
  Map<String, String> getAllConnectionStates();
}
```

#### LoggingService
Centralized logging with structured output and different log levels.

```dart
class LoggingService {
  // Logging methods
  void debug(String message, [String? tag]);
  void info(String message, [String? tag]);
  void warning(String message, [String? tag]);
  void error(String message, [String? tag, dynamic error]);
  
  // Configuration
  void setLogLevel(LogLevel level);
  void enableConsoleLogging(bool enabled);
}
```

## 🚀 Usage Examples

### Basic Setup and Initialization

```dart
import 'package:muse_app/controllers/muse_controller.dart';

class MuseApp extends StatefulWidget {
  @override
  _MuseAppState createState() => _MuseAppState();
}

class _MuseAppState extends State<MuseApp> {
  final MuseController _controller = MuseController.createDefault();
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    _controller.devices$.listen((devices) {
      setState(() => _devices = devices);
    });

    _controller.status$.listen((status) {
      setState(() => _status = status);
    });

    _controller.errorMessage$.listen((error) {
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    });
  }

  Future<void> _initializeSDK() async {
    final success = await _controller.initialize();
    if (success) {
      print('SDK initialized successfully');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Muse EEG App')),
      body: Column(
        children: [
          Text('Status: $_status'),
          ElevatedButton(
            onPressed: _initializeSDK,
            child: Text('Initialize SDK'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _devices.length,
              itemBuilder: (context, index) {
                final device = _devices[index];
                return ListTile(
                  title: Text(device.name),
                  subtitle: Text('${device.id} - ${device.connectionState}'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
```

### Signal Acquisition

```dart
Future<void> startEegAcquisition(String deviceId) async {
  // Check if device supports EEG
  if (!_controller.canStartSignal(deviceId, 'eeg')) {
    final error = _controller.getUnsupportedSignalError(deviceId, 'eeg');
    print('Cannot start EEG: $error');
    return;
  }

  // Start EEG signal acquisition
  final success = await _controller.startEeg(deviceId);
  if (success) {
    print('EEG acquisition started successfully');
  }
}
```

### Preset Management

```dart
Future<void> configureDevicePreset(String deviceId) async {
  // Get available presets
  final presets = await _controller.getSupportedPresets(deviceId);
  
  // Find a preset that supports EEG and PPG
  final eegPpgPreset = presets.firstWhere(
    (preset) => preset.supportsEeg && preset.supportsPpg,
    orElse: () => presets.first,
  );

  // Set the preset
  final success = await _controller.setPreset(deviceId, eegPpgPreset.name);
  if (success) {
    print('Preset ${eegPpgPreset.name} set successfully');
  }
}
```

## 🎯 Best Practices

### 1. Use MuseController for UI Development

```dart
// ✅ RECOMMENDED: Use MuseController for UI
final controller = MuseController.createDefault();

// Reactive streams for UI updates
controller.devices$.listen((devices) => updateDeviceList(devices));
controller.signals$.listen((signals) => updateSignalStates(signals));
controller.errorMessage$.listen((error) => showErrorSnackBar(error));
```

### 2. Check Signal Support Before Starting

```dart
Future<void> startSignalSafely(String deviceId, String signalType) async {
  if (!controller.canStartSignal(deviceId, signalType)) {
    final error = controller.getUnsupportedSignalError(deviceId, signalType);
    print('Cannot start $signalType: $error');
    return;
  }

  // Start the signal
  switch (signalType) {
    case 'eeg':
      await controller.startEeg(deviceId);
      break;
    case 'ppg':
      await controller.startPpg(deviceId);
      break;
    case 'optics':
      await controller.startFnir(deviceId);
      break;
  }
}
```

### 3. Handle Errors Gracefully

```dart
void setupErrorHandling() {
  controller.errorMessage$.listen((errorMessage) {
    if (errorMessage != null) {
      showErrorDialog(errorMessage);
    }
  });

  controller.retryAttempts$.listen((attempt) {
    showRetryProgress(attempt);
  });
}
```

### 4. Clean Up Resources

```dart
@override
void dispose() {
  controller.dispose();
  super.dispose();
}
```

## 📚 Related Documentation

### Tutorials
- **[Connection Tutorial](../docs/tutorials/connection_tutorial.md)**: Complete guide to device discovery, connection, and signal acquisition
- **[EEG Signals](../docs/tutorials/use_eeg_signals.md)**: Working with brain electrical activity data
- **[PPG Signals](../docs/tutorials/use_ppg_signals.md)**: Heart rate and pulse monitoring
- **[fNIRS Signals](../docs/tutorials/use_fNIR_signals.md)**: Optical hemodynamics measurement
- **[Device Presets](../docs/tutorials/manage_device_presets.md)**: Configuring device signal capabilities

### Architecture Documentation
- **[Android Layer](../android/app/src/main/kotlin/README.md)**: Kotlin native implementation
- **[Testing](../test/README.md)**: Testing strategy and test coverage
- **[Main README](../README.md)**: Project overview and getting started guide

## 🔧 Development Guidelines

### Code Style
- **Dart Style**: Follows Dart/Flutter style guide with comprehensive documentation
- **Documentation**: DartDoc-style documentation for all public APIs
- **Error Handling**: Consistent error handling patterns with user-friendly messages
- **Testing**: Comprehensive test coverage with descriptive test names

### Performance Considerations
- **Memory Management**: Efficient memory usage for real-time data streaming
- **Stream Optimization**: Optimized stream processing for minimal CPU usage
- **State Management**: Efficient state updates with minimal rebuilds
- **Resource Cleanup**: Proper disposal of controllers and streams

### Extension Points
- **Custom Services**: Easy integration of custom service implementations
- **Signal Types**: Extensible architecture for new signal types
- **Error Handling**: Customizable error handling and recovery strategies
- **Data Processing**: Pluggable data processing pipelines

## 🚀 Getting Started

### Quick Start
1. **Import the controller**: `import 'package:muse_app/controllers/muse_controller.dart';`
2. **Create instance**: `final controller = MuseController.createDefault();`
3. **Set up listeners**: Subscribe to reactive streams for UI updates
4. **Initialize SDK**: `await controller.initialize();`
5. **Start scanning**: `await controller.startScan();`
6. **Connect to device**: `await controller.connect(deviceId);`
7. **Start signals**: `await controller.startEeg(deviceId);`

### Dependencies
- **Flutter**: 3.35.0+
- **Dart**: 3.9.0+
- **Platform Channels**: Built-in Flutter platform channel support
- **Native SDK**: Muse SDK 8.0.0+ (handled by native layer)

---

**Last Updated**: Dart Application Layer Documentation v1.0.0  
**Compatible With**: Flutter 3.35.0+, Dart 3.9.0+, Muse SDK 8.0.0+

## Architecture Overview

### MusePlatformChannel vs MuseController: Key Differences

The application uses two distinct classes for different purposes in the architecture:

#### **MusePlatformChannel** - Low-Level Platform Bridge
- **Purpose**: Direct interface to native platform code (Android/iOS)
- **Architecture**: Singleton that manages Flutter platform channels
- **Responsibilities**:
  - Raw communication with native Muse SDK
  - Device discovery and connection management
  - Signal control (start/stop EEG, PPG, fNIR)
  - Quality measurement controls
  - Preset management
  - Real-time data streaming from native side
  - Error handling and validation
- **Usage**: Used internally by MuseController; not recommended for direct UI usage

#### **MuseController** - High-Level Application Facade
- **Purpose**: UI-friendly controller that manages application state
- **Architecture**: Regular class that wraps MusePlatformChannel
- **Responsibilities**:
  - State management for UI components
  - Reactive streams for UI updates
  - Business logic and error handling
  - Auto-reconnection management
  - Device signal state tracking
  - Preset validation and signal compatibility
  - User-friendly error messages
- **Usage**: Recommended for all UI components and application logic

#### **When to Use Which**:

**Use MusePlatformChannel when:**
- Building lower-level services
- Need direct access to raw data streams
- Implementing custom business logic
- Working with platform-specific features

**Use MuseController when:**
- Building UI components
- Need reactive state management
- Want automatic error handling and recovery
- Need device state tracking
- Building application features

#### **Example Usage Patterns**:

```dart
// Direct platform usage (not recommended for UI)
final channel = MusePlatformChannel();
await channel.connectDevice(deviceId);
channel.eegStream.listen((data) => processRawData(data));

// Controller usage (recommended for UI)
final controller = MuseController.createDefault();
await controller.connect(deviceId);
controller.signals$.listen((states) => updateUI(states));
```

### Clean Architecture Pattern

The application follows a clean architecture pattern with clear separation of concerns:

```
┌─────────────────────────────────────────────────────────────┐
│                    Presentation Layer                       │
│                        (main.dart)                         │
│  • UI Definition & Layout                                   │
│  • User Interactions                                        │
│  • UI State Management                                      │
│  • Presentation Logic                                       │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      │ Controller API Calls
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                   Controller Layer                          │
│                 (MuseController)                            │
│  • Business Logic Orchestration                             │
│  • Error Handling & Recovery                                │
│  • State Management                                         │
│  • Reactive Streams (UI-ready)                              │
│  • Event Processing                                         │
│  • Auto-reconnection & Retry                                │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      │ Service Calls
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                    Service Layer                            │
│              (MusePlatformChannel, etc.)                    │
│  • Platform Channel Communication                           │
│  • Native SDK Integration                                   │
│  • Raw Data Processing                                      │
│  • Utility Services                                         │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      │ Platform Channels
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                   Native Layer                              │
│              (Android/iOS Muse SDK)                         │
│  • Native Muse SDK Integration                              │
│  • Bluetooth Communication                                  │
│  • Device Hardware Control                                  │
└─────────────────────────────────────────────────────────────┘
```

### API Usage Guidelines

#### **For UI Development: Use MuseController**
The `MuseController` provides a clean, reactive API optimized for UI development:

```dart
// ✅ RECOMMENDED: Use MuseController for UI
final controller = MuseController.createDefault();

// Reactive streams for UI updates
controller.devices$.listen((devices) => updateDeviceList(devices));
controller.signals$.listen((signals) => updateSignalStates(signals));
controller.errorMessage$.listen((error) => showErrorSnackBar(error));

// Business logic with validation
await controller.connect(deviceId);
await controller.startEeg(deviceId);
```

#### **For Service Development: Use MusePlatformChannel**
The `MusePlatformChannel` provides direct platform access for custom services:

```dart
// ✅ FOR SERVICES: Use MusePlatformChannel for custom logic
final channel = MusePlatformChannel();

// Direct platform communication
await channel.connectDevice(deviceId);
await channel.startEeg(deviceId);

// Raw data streams
channel.eegStream.listen((rawData) => processRawEEG(rawData));
```

#### **Architecture Relationship**
```
UI Layer (main.dart)
    ↓ uses
MuseController (High-Level)
    ↓ uses  
MusePlatformChannel (Low-Level)
    ↓ uses
Native Muse SDK
```

### Public API (MuseController)

The `MuseController` provides a clean, reactive API for all Muse SDK operations:

#### Core Operations
```dart
// SDK Management
Future<bool> initialize()
Future<void> startScan()
Future<void> stopScan()
Future<void> connect(String deviceId)
Future<void> disconnect(String deviceId)

// State Getters
bool get isScanning

// Factory Constructor
factory MuseController.createDefault()  // Creates controller with default dependencies
```

#### Signal Control
```dart
// Primary Signals
Future<bool> startEeg(String deviceId)
Future<void> stopEeg(String deviceId)
Future<bool> startPpg(String deviceId)
Future<void> stopPpg(String deviceId)
Future<bool> startFnir(String deviceId)
Future<void> stopFnir(String deviceId)

// Quality Measurements
Future<void> startEegQuality(String deviceId)
Future<void> stopEegQuality(String deviceId)
Future<void> startPpgQuality(String deviceId)
Future<void> stopPpgQuality(String deviceId)
Future<void> startFnirQuality(String deviceId)
Future<void> stopFnirQuality(String deviceId)

// Artifacts & EEG-Derived
Future<void> startArtifacts(String deviceId)
Future<void> stopArtifacts(String deviceId)
Future<void> startHsiPrecision(String deviceId)
Future<void> stopHsiPrecision(String deviceId)
Future<void> startBandPowers(String deviceId)
Future<void> stopBandPowers(String deviceId)
Future<void> startEegDerived(String deviceId)
Future<void> stopEegDerived(String deviceId)
```

#### Preset Management
```dart
Future<List<PresetOption>> getSupportedPresets(String deviceId)
Future<String?> getCurrentPreset(String deviceId)
Future<bool> setPreset(String deviceId, String presetName)  // Manages isApplyingPreset lifecycle
Future<void> fetchPresetInfo(String deviceId)
bool canStartSignal(String deviceId, String signalType)
String? getUnsupportedSignalError(String deviceId, String signalType)
```

#### Reactive Streams
```dart
Stream<List<MuseDevice>> get devices$           // Device discovery updates
Stream<String> get status$                      // Status messages
Stream<String?> get errorMessage$               // Error notifications
Stream<Map<String, DeviceSignalState>> get signals$  // Signal state updates
Stream<ConnectionRetryAttempt> get retryAttempts$    // Retry attempt notifications
Stream<String> get scanStatus$                  // UI-ready scan status messages
```

#### Retry Management
```dart
Map<String, dynamic> getScanRetryStatus()
Map<String, dynamic> getDeviceRetryStats(String deviceId)
Map<String, dynamic> getAllRetryStats()
```

### Usage Example

```dart
// Initialize controller with default dependencies (recommended for UI)
final controller = MuseController.createDefault();

// Subscribe to reactive streams
controller.devices$.listen((devices) {
  // Update UI with discovered devices
});

controller.scanStatus$.listen((scanStatus) {
  // Update UI with scan status: "Ready to scan", "Retrying scan... (1/3)", etc.
});

controller.errorMessage$.listen((error) {
  // Display error messages to user
});

controller.signals$.listen((signals) {
  // Update UI with signal states including isApplyingPreset
});

// Perform operations
await controller.initialize();
await controller.startScan();
await controller.connect('AA:BB:CC:DD:EE:FF');
await controller.startEeg('AA:BB:CC:DD:EE:FF');

// Set preset (controller manages isApplyingPreset lifecycle)
await controller.setPreset('AA:BB:CC:DD:EE:FF', 'Preset Name');

// Clean up
await controller.dispose();
```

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

## Documentation

### Code Documentation Standards

All Dart modules in this project follow comprehensive documentation standards using DartDoc style:

- **Class Documentation**: Each class includes a detailed docstring explaining its purpose, responsibilities, and key features
- **Function Documentation**: All public methods include DartDoc-style docstrings with `[param]` and `Returns` clauses
- **Library Documentation**: Each file includes a library-level docstring explaining the module's role in the architecture
- **Inline Comments**: Strategic comments for non-obvious logic and complex algorithms

#### Documentation Style Migration

**Previous Style (Sphinx)**: Used `:param:` and `:return:` clauses
```dart
/// :param deviceId: The unique identifier of the device.
/// :return: True if successful, false otherwise.
```

**Current Style (DartDoc)**: Uses `[param]` and `Returns` clauses
```dart
/// [deviceId] The unique identifier of the device.
/// 
/// Returns true if successful, false otherwise.
```

**Preserved Information**: All original documentation content was preserved during the migration - only the formatting syntax was updated to follow DartDoc conventions.

### Documentation Coverage

- ✅ **main.dart**: Complete class and function documentation for UI components
- ✅ **controllers/**: Full documentation for MuseController facade and all public methods
- ✅ **models/**: Comprehensive documentation for all data models and utility classes
- ✅ **services/**: Complete documentation for all service classes and their methods

### Documentation Examples

#### Class Documentation
```dart
/// Controller facade for Muse SDK operations.
/// 
/// This module provides a high-level interface between the UI layer and the native Muse SDK.
/// It implements the facade pattern to simplify complex SDK operations and provides reactive
/// streams for real-time UI updates. The controller manages device discovery, connection
/// lifecycle, signal acquisition, and error handling with automatic retry mechanisms.
class MuseController {
```

#### Function Documentation
```dart
/// Start device discovery scan.
/// 
/// Initiates a Bluetooth scan to discover nearby Muse EEG devices. The scan
/// will continue until manually stopped or until devices are found. Discovered
/// devices are emitted through the devices$ stream.
/// 
/// Requires the SDK to be initialized first. Automatically handles retry logic
/// for failed scan operations.
/// 
/// Returns a Future that completes when the scan is initiated.
Future<void> startScan() async {
```

## Last Updated

- **Date**: iOS Swift Code Structure Alignment Complete
- **Version**: 8.6.0
- **Status**: Complete structural alignment between iOS Swift and Android Kotlin codebases with identical module organization
- **Documentation Changes**: 
  - ✅ **Documentation Style Migration**: All classes and functions converted from Sphinx-style to DartDoc-style docstrings
  - ✅ **Parameter Documentation**: All function parameters now use `[param]` format instead of `:param:`
  - ✅ **Return Value Documentation**: All return values now use `Returns` format instead of `:return:`
  - ✅ **Complete Code Documentation**: All classes and functions documented with DartDoc-style docstrings
  - ✅ **Library Documentation**: Each module includes comprehensive library-level documentation
  - ✅ **Usage Examples**: Key classes include usage examples in documentation
  - ✅ **Architecture Documentation**: Clear explanation of each module's role in the overall architecture
- **Code Cleanup**: 
  - ✅ **Removed Unnecessary `library;` Declarations**: Cleaned up all unnecessary library declarations that weren't adding value
  - ✅ **Simplified Code Structure**: Removed redundant declarations while preserving all functionality
- **Architecture Changes**: 
  - ✅ **Clean Architecture**: Complete separation of presentation, controller, and service layers
  - ✅ **Controller Facade**: `MuseController` as single entry point for all Muse SDK operations
  - ✅ **Factory Constructor**: `MuseController.createDefault()` for easy UI initialization
  - ✅ **UI-Ready Streams**: `scanStatus$` provides pre-formatted scan status messages
  - ✅ **Preset Lifecycle Management**: Controller owns `isApplyingPreset` state and signal resets
  - ✅ **Pure Presentation Layer**: `main.dart` contains only UI logic and user interactions
  - ✅ **Reactive API**: Stream-based reactive programming with comprehensive error handling
  - ✅ **Service Layer**: Specialized services for logging, retry management, and platform communication
  - ✅ **No Code Duplication**: All business logic centralized in controller, UI only handles presentation
  - ✅ **Better Testability**: Clear separation allows independent testing of UI and business logic
  - ✅ **Enhanced Maintainability**: Single responsibility principle applied throughout architecture
- **iOS Swift Structure Alignment**: 
  - ✅ **Perfect Module Alignment**: iOS Swift code structure now exactly matches Android Kotlin structure
  - ✅ **Utils Directory Organization**: Moved `MuseLogger.swift` to `utils/` directory to match Android `utils/MuseLogger.kt`
  - ✅ **Centralized Data Listener Management**: Implemented `registerTypeForDevices` pattern similar to Kotlin
  - ✅ **Listener Tracking**: Added `dataListeners` and `artifactListeners` maps for proper listener management
  - ✅ **Consistent API**: All signal methods now support optional `deviceId` parameter for "all devices" operations
  - ✅ **Code Reusability**: Eliminated repetitive code across signal types using centralized registration functions
  - ✅ **Error Handling**: Centralized error handling and logging for all listener operations
  - ✅ **Memory Management**: Proper tracking and cleanup of listeners to prevent memory leaks
  - ✅ **Platform Consistency**: iOS implementation now matches Android Kotlin patterns and architecture
  - ✅ **Structural Parity**: Both platforms now have identical module organization and file structure
- **Previous Features**: 
  - ✅ EEG/AUX channel support with dynamic channel handling
  - ✅ Channel naming standardization (EEG1-EEG4, AUX channels)
  - ✅ Backward compatibility with legacy eegData format
  - ✅ Device-specific AUX channel availability
  - ✅ Comprehensive migration guide from old anatomical names
