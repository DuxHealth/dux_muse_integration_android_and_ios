# Android Native Layer Documentation

This directory contains the Android native implementation that bridges the Flutter application with the Muse SDK. The Kotlin code provides a robust, production-ready interface for device discovery, connection management, signal acquisition, and real-time data streaming.

## 🏗️ Architecture Overview

### Design Patterns

The Android native layer implements several well-established design patterns to ensure clean, maintainable, and extensible code:

#### **1. Bridge Pattern**
- **Implementation**: `FlutterBridge` class
- **Purpose**: Provides a bridge between Flutter and native Android code
- **Benefits**: Decouples Flutter UI from native implementation, enables platform-specific optimizations
- **Usage**: Handles method channel calls and event channel streaming between Flutter and native layers

#### **2. Factory Pattern**
- **Implementation**: `ConnectionListenerFactory`, `DataListenerFactory`, `ErrorListenerFactory`
- **Purpose**: Creates specialized listener instances for different Muse SDK events
- **Benefits**: Encapsulates listener creation logic, provides consistent listener configuration
- **Usage**: `DataListenerFactory.create()` creates data listeners with custom handlers and connection state checkers

#### **3. Dependency Injection Pattern**
- **Implementation**: `MuseService` constructor with `EventEmitter` parameter
- **Purpose**: Injects event emission capability into the service layer
- **Benefits**: Enables testing with mock emitters, provides flexible event handling
- **Usage**: `MuseService(context, emitter)` receives event emitter as constructor dependency

#### **4. Registry Pattern**
- **Implementation**: `DeviceRegistry` class
- **Purpose**: Centralizes device instance management and provides device pooling
- **Benefits**: Efficient device lifecycle management, prevents duplicate device instances
- **Usage**: `deviceRegistry.getOrCreate(deviceId)` manages device instances with automatic creation

#### **5. Strategy Pattern**
- **Implementation**: `PermissionChecker` interface with `AndroidPermissionChecker` implementation
- **Purpose**: Provides different permission checking strategies
- **Benefits**: Enables testing with mock permission checkers, supports different permission systems
- **Usage**: `PermissionManager` uses `PermissionChecker` strategy for permission validation

#### **6. Observer Pattern**
- **Implementation**: Muse SDK listeners (`MuseListener`, `MuseConnectionListener`, `MuseDataListener`)
- **Purpose**: Enables reactive programming with Muse SDK events
- **Benefits**: Decouples event sources from event handlers, supports multiple observers
- **Usage**: `MuseService` registers listeners to observe device discovery, connection, and data events

#### **7. Command Pattern**
- **Implementation**: `FlutterBridge.Callbacks` interface
- **Purpose**: Encapsulates method channel operations as callable commands
- **Benefits**: Provides uniform interface for all Flutter-to-native operations
- **Usage**: Each callback method represents a command that can be invoked from Flutter

#### **8. Adapter Pattern**
- **Implementation**: `EventPayloadMapper` class
- **Purpose**: Adapts typed `AppEvent` objects to generic event format
- **Benefits**: Provides compatibility between typed events and generic event system
- **Usage**: Converts `AppEvent` objects to type/payload format for Flutter bridge

#### **9. Singleton Pattern**
- **Implementation**: `DuxMuseLogger` object, `Constants` object
- **Purpose**: Ensures single instance for logging and configuration
- **Benefits**: Consistent logging configuration, centralized constants management
- **Usage**: `DuxMuseLogger.d()` provides global logging access, `Constants.Channels.METHODS` provides centralized configuration

#### **10. Template Method Pattern**
- **Implementation**: `DataListenerFactory.create()` with packet type-specific processing
- **Purpose**: Defines algorithm structure while allowing specific steps to vary
- **Benefits**: Consistent data processing flow with type-specific implementations
- **Usage**: Common listener structure with different payload building strategies per packet type

#### **11. Facade Pattern**
- **Implementation**: `MuseService` class
- **Purpose**: Provides simplified interface to complex Muse SDK operations
- **Benefits**: Hides complexity of device management, listener registration, and data streaming
- **Usage**: `MuseService.startEeg()` encapsulates complex EEG streaming setup

#### **12. Builder Pattern**
- **Implementation**: `DeviceInfoMapper.build()` methods
- **Purpose**: Constructs complex device information objects step by step
- **Benefits**: Flexible object construction, readable configuration
- **Usage**: `DeviceInfoMapper.buildComprehensive()` builds detailed device information maps

#### **13. State Pattern**
- **Implementation**: Device connection state management
- **Purpose**: Manages device connection lifecycle states
- **Benefits**: Clean state transitions, prevents invalid state operations
- **Usage**: Connection state checking in listeners and service methods

#### **14. Proxy Pattern**
- **Implementation**: `MainActivity` as proxy for `MuseService`
- **Purpose**: Provides controlled access to Muse SDK operations
- **Benefits**: Adds permission validation, error handling, and lifecycle management
- **Usage**: `MainActivity` methods proxy to `MuseService` with additional validation

#### **15. Chain of Responsibility Pattern**
- **Implementation**: Error handling and permission validation chains
- **Purpose**: Processes requests through a chain of handlers
- **Benefits**: Flexible error handling, modular permission validation
- **Usage**: Permission validation before SDK operations, error propagation through layers

The Android native layer follows a clean, modular architecture with clear separation of concerns:

```
┌─────────────────────────────────────────────────────────────┐
│                    Flutter Layer                            │
│                  (Dart/Flutter)                             │
└─────────────────────┬───────────────────────────────────────┘
                      │ Platform Channels
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                   Bridge Layer                              │
│                 (FlutterBridge)                             │
│  • Method Channel Handler                                   │
│  • Event Channel Management                                 │
│  • Callback Interface                                       │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                   Service Layer                             │
│                 (MuseService)                               │
│  • Device Management                                        │
│  • Connection Lifecycle                                     │
│  • Signal Control                                           │
│  • Data Streaming                                           │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                   Muse SDK Layer                            │
│              (libmuse-android.jar)                          │
│  • Native Muse SDK Integration                              │
│  • Bluetooth Communication                                  │
│  • Device Hardware Control                                  │
└─────────────────────────────────────────────────────────────┘
```

## 📁 Directory Structure

```
android/app/src/main/kotlin/com/example/muse_app/
├── MainActivity.kt                    # Main Flutter activity and entry point
├── bridge/                           # Flutter platform channel bridge
│   ├── FlutterBridge.kt              # Main bridge implementation
│   └── events/                       # Event system
│       ├── AppEvent.kt               # Typed event definitions
│       └── EventPayloadMapper.kt     # Event payload mapping
├── config/                           # Configuration and constants
│   ├── Constants.kt                  # Application constants
│   └── HsiPrecision.kt               # HSI precision configuration
├── muse/                             # Muse SDK integration
│   ├── MuseService.kt                # Core Muse service implementation
│   ├── DeviceInfoMapper.kt           # Device information mapping
│   ├── DeviceRegistry.kt             # Device registry and management
│   └── listeners/                    # Muse SDK listeners
│       ├── ConnectionListenerFactory.kt  # Connection listener factory
│       ├── DataListenerFactory.kt        # Data listener factory
│       └── ErrorListenerFactory.kt       # Error listener factory
├── permissions/                      # Permission management
│   └── PermissionManager.kt          # Runtime permission handling
└── utils/                           # Utility classes
    ├── MainThread.kt                 # Main thread utilities
    └── MuseLogger.kt                 # Centralized logging
```

## 🔧 Core Components

### MainActivity.kt

The main entry point that extends `FlutterActivity` and orchestrates the entire native layer.

**Key Responsibilities:**
- Flutter engine configuration and platform channel setup
- Permission management and runtime permission handling
- Muse SDK initialization and lifecycle management
- Device scanning and connection orchestration
- Event emission to Flutter layer

**Key Features:**
- **Permission Handling**: Automatic runtime permission requests for Bluetooth and location
- **SDK Lifecycle**: Proper initialization and cleanup of Muse SDK resources
- **Error Handling**: Comprehensive error handling with user-friendly messages
- **Event Broadcasting**: Real-time event emission to Flutter via EventChannel

```kotlin
class MainActivity : FlutterActivity() {
    private lateinit var museService: MuseService
    private lateinit var bridge: FlutterBridge
    private lateinit var permissionManager: PermissionManager
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Initialize services and bind platform channels
    }
}
```

### FlutterBridge.kt

The bridge layer that handles all communication between Flutter and the native Android layer.

**Key Responsibilities:**
- Method channel handling for Flutter-to-native communication
- Event channel management for native-to-Flutter data streaming
- Callback interface implementation for method channel operations
- Event payload mapping and serialization

**Key Features:**
- **Method Channel**: Handles all Flutter method calls (initialize, scan, connect, etc.)
- **Event Channel**: Streams real-time data to Flutter (device discovery, data packets, errors)
- **Type Safety**: Strongly typed callback interface for all operations
- **Error Handling**: Comprehensive error handling with proper error codes

```kotlin
class FlutterBridge(
    private val messenger: BinaryMessenger,
    private val permissions: PermissionManager,
    private val callbacks: Callbacks
) {
    interface Callbacks {
        fun initializeSdk(result: MethodChannel.Result)
        fun startDeviceScan(result: MethodChannel.Result)
        fun connectDevice(deviceId: String?, result: MethodChannel.Result)
        // ... other callbacks
    }
}
```

### MuseService.kt

The core service that manages all Muse SDK operations and device interactions.

**Key Responsibilities:**
- Muse SDK initialization and configuration
- Device discovery and scanning management
- Device connection and disconnection lifecycle
- Signal acquisition control (EEG, PPG, fNIRS)
- Quality measurement management
- Preset configuration and management
- Real-time data streaming and processing

**Key Features:**
- **Device Management**: Complete device lifecycle management with registry
- **Signal Control**: Per-signal start/stop operations with validation
- **Quality Monitoring**: Real-time signal quality assessment
- **Preset Management**: Dynamic device configuration based on presets
- **Data Streaming**: High-performance real-time data streaming
- **Error Recovery**: Automatic error detection and recovery mechanisms

```kotlin
class MuseService(
    private val context: Context,
    private val emitter: EventEmitter
) {
    interface EventEmitter {
        fun emit(type: String, data: Map<String, Any>)
    }
    
    // Core operations
    fun initialize(): Boolean
    fun startScan(): Boolean
    fun connect(deviceId: String?): Boolean
    fun startEeg(deviceId: String?): Boolean
    // ... other operations
}
```

### DeviceRegistry.kt

Manages device instances and provides centralized device access.

**Key Responsibilities:**
- Device instance pooling and management
- Device state tracking and validation
- Device information caching and retrieval
- Device lifecycle management

**Key Features:**
- **Instance Pooling**: Efficient device instance management
- **State Tracking**: Real-time device state monitoring
- **Information Caching**: Cached device information for performance
- **Lifecycle Management**: Proper device cleanup and resource management

### PermissionManager.kt

Handles all runtime permission requirements for the Muse SDK.

**Key Responsibilities:**
- Runtime permission checking and validation
- Permission request handling
- Permission status reporting to Flutter
- Permission result processing

**Key Features:**
- **Required Permissions**: Bluetooth, location, and storage permissions
- **Status Reporting**: Real-time permission status updates
- **Request Handling**: Automatic permission request flow
- **Result Processing**: Permission result validation and reporting

```kotlin
class PermissionManager(
    private val required: Array<String>,
    private val requestCode: Int,
    private val checker: PermissionChecker
) {
    fun hasRequiredPermissions(): Boolean
    fun requestRequiredPermissions(activity: Activity)
    fun onRequestPermissionsResult(...): PermissionReport?
}
```

## 🎯 Key Classes and Functions

### MuseService - Core Operations

#### Device Management
```kotlin
// Initialize Muse SDK
fun initialize(): Boolean

// Device scanning
fun startScan(): Boolean
fun stopScan(): Boolean

// Device connection
fun connect(deviceId: String?): Boolean
fun disconnect(deviceId: String?): Boolean
```

#### Signal Control
```kotlin
// Primary signals
fun startEeg(deviceId: String?): Boolean
fun stopEeg(deviceId: String?): Boolean
fun startPpg(deviceId: String?): Boolean
fun stopPpg(deviceId: String?): Boolean
fun startFnir(deviceId: String?): Boolean
fun stopFnir(deviceId: String?): Boolean

// Quality measurements
fun startEegQuality(deviceId: String?): Boolean
fun startPpgQuality(deviceId: String?): Boolean
fun startFnirQuality(deviceId: String?): Boolean
```

#### Device Information
```kotlin
// Get device information
fun getDeviceInfo(deviceId: String?): Map<String, Any>?
fun getAllDeviceInfo(): List<Map<String, Any>>

// Preset management
fun getCurrentPreset(deviceId: String?): String?
fun setPreset(deviceId: String?, presetName: String): Boolean
```

### FlutterBridge - Platform Communication

#### Method Channel Operations
```kotlin
interface Callbacks {
    // SDK operations
    fun initializeSdk(result: MethodChannel.Result)
    fun startDeviceScan(result: MethodChannel.Result)
    fun stopDeviceScan(result: MethodChannel.Result)
    
    // Device operations
    fun connectDevice(deviceId: String?, result: MethodChannel.Result)
    fun disconnectDevice(deviceId: String?, result: MethodChannel.Result)
    
    // Signal operations
    fun startEeg(deviceId: String?, result: MethodChannel.Result)
    fun stopEeg(deviceId: String?, result: MethodChannel.Result)
    // ... other signal operations
}
```

#### Event Channel Streaming
```kotlin
// Event emission to Flutter
fun emit(type: String, data: Map<String, Any>)
fun emitEvent(event: AppEvent)

// Event types
object EventTypes {
    const val DEVICE_DISCOVERY = "device_discovery"
    const val CONNECTION_STATUS = "connection_status"
    const val DATA_PACKET = "data_packet"
    const val ERROR = "error"
    // ... other event types
}
```

### DeviceInfoMapper - Device Information

#### Device Information Mapping
```kotlin
object DeviceInfoMapper {
    fun build(muse: Muse, includeExtendedInfo: Boolean = false): Map<String, Any>
    
    // Device properties
    fun getDeviceName(muse: Muse): String
    fun getDeviceModel(muse: Muse): String
    fun getFirmwareVersion(muse: Muse): String?
    fun getBatteryLevel(muse: Muse): Double?
    fun getEegChannels(muse: Muse): List<String>
}
```

## 🔄 Data Flow

### 1. Flutter to Native (Method Calls)

```
Flutter (Dart) → MethodChannel → FlutterBridge → MuseService → Muse SDK
```

**Example Flow:**
1. Flutter calls `museController.startEeg(deviceId)`
2. Method channel receives call in `FlutterBridge`
3. Bridge delegates to `MuseService.startEeg()`
4. Service calls Muse SDK to start EEG streaming
5. Result returned through method channel to Flutter

### 2. Native to Flutter (Event Streaming)

```
Muse SDK → MuseService → EventEmitter → FlutterBridge → EventChannel → Flutter (Dart)
```

**Example Flow:**
1. Muse SDK emits EEG data packet
2. `MuseService` receives data via listener
3. Service processes and formats data
4. Data emitted via `EventEmitter` to `FlutterBridge`
5. Bridge streams data via `EventChannel` to Flutter
6. Flutter receives data in reactive stream

## 🛡️ Error Handling

### Error Categories

#### SDK Errors
- **SDK_NOT_INITIALIZED**: Muse SDK not properly initialized
- **SDK_INIT_ERROR**: Failed to initialize Muse SDK
- **PERMISSION_DENIED**: Required permissions not granted

#### Device Errors
- **DEVICE_NOT_FOUND**: Device not found in registry
- **DEVICE_NOT_CONNECTED**: Device not in connected state
- **DEVICE_VALIDATION_FAILED**: Device validation failed
- **CONNECTION_ERROR**: Device connection failed

#### Signal Errors
- **STREAMING_ERROR**: Signal streaming failed
- **QUALITY_START_ERROR**: Quality measurement start failed
- **QUALITY_STOP_ERROR**: Quality measurement stop failed

### Error Handling Pattern

```kotlin
try {
    val result = museService.startEeg(deviceId)
    if (result) {
        result.success(true)
    } else {
        result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start EEG", null)
    }
} catch (e: Exception) {
    MuseLogger.e("Error starting EEG for device $deviceId", TAG, e)
    result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start EEG", e.message)
}
```

## 📊 Performance Considerations

### Memory Management
- **Device Registry**: Efficient device instance pooling
- **Listener Management**: Proper listener registration and cleanup
- **Data Streaming**: Optimized data processing and emission
- **Resource Cleanup**: Proper SDK resource cleanup on app termination

### Threading
- **Main Thread**: UI operations and Flutter communication
- **Background Threads**: Muse SDK operations and data processing
- **Thread Safety**: Proper synchronization for shared resources

### Data Processing
- **Streaming Optimization**: Efficient real-time data processing
- **Memory Efficiency**: Minimal memory allocation during data streaming
- **Battery Optimization**: Efficient power management for continuous operation

## 🔧 Configuration

### Constants.kt

Central configuration file containing all application constants:

```kotlin
object Constants {
    // Channel names
    object Channels {
        const val METHOD_CHANNEL = "muse_methods"
        const val EVENT_CHANNEL = "muse_events"
    }
    
    // Error codes
    object ErrorCodes {
        const val SDK_NOT_INITIALIZED = "SDK_NOT_INITIALIZED"
        const val DEVICE_NOT_FOUND = "DEVICE_NOT_FOUND"
        const val CONNECTION_ERROR = "CONNECTION_ERROR"
        // ... other error codes
    }
    
    // Event types
    object EventTypes {
        const val DEVICE_DISCOVERY = "device_discovery"
        const val CONNECTION_STATUS = "connection_status"
        const val DATA_PACKET = "data_packet"
        // ... other event types
    }
}
```

### Permissions

Required permissions for Muse SDK operation:

```kotlin
object Permissions {
    val REQUIRED = arrayOf(
        Manifest.permission.BLUETOOTH,
        Manifest.permission.BLUETOOTH_ADMIN,
        Manifest.permission.ACCESS_FINE_LOCATION,
        Manifest.permission.ACCESS_COARSE_LOCATION
    )
    const val REQUEST_CODE = 1001
}
```

## 🧪 Testing

### Unit Testing
- **Service Testing**: Mock Muse SDK for service layer testing
- **Bridge Testing**: Mock Flutter channels for bridge testing
- **Permission Testing**: Mock permission scenarios

### Integration Testing
- **End-to-End**: Full Flutter-to-native communication testing
- **Device Testing**: Real device connection and data streaming
- **Error Scenarios**: Comprehensive error handling testing

### Test Structure
```
androidTest/
├── MuseServiceTest.kt           # Service layer tests
├── FlutterBridgeTest.kt         # Bridge layer tests
├── PermissionManagerTest.kt     # Permission handling tests
└── IntegrationTest.kt           # End-to-end tests
```

## 🚀 Development Guidelines

### Code Style
- **Kotlin Style**: Follow Android Kotlin style guide
- **Documentation**: Comprehensive KDoc documentation for all public APIs
- **Error Handling**: Consistent error handling patterns
- **Logging**: Structured logging with appropriate log levels

### Best Practices
- **Resource Management**: Proper cleanup of SDK resources
- **Thread Safety**: Safe concurrent access to shared resources
- **Performance**: Optimized data processing and memory usage
- **Error Recovery**: Graceful error handling and recovery

### Debugging
- **Logging**: Comprehensive logging with `MuseLogger`
- **Error Tracking**: Detailed error information and stack traces
- **Performance Monitoring**: Memory and CPU usage monitoring
- **Device State**: Real-time device state tracking and reporting

## 📚 Related Documentation

- **[Flutter Bridge Documentation](bridge/README.md)**: Detailed bridge layer documentation
- **[Muse SDK Documentation](muse/README.md)**: Muse SDK integration guide
- **[Permission Management](permissions/README.md)**: Permission handling guide
- **[Configuration Guide](config/README.md)**: Configuration and constants reference

## 🔄 Migration and Updates

### Version Compatibility
- **Muse SDK**: Compatible with Muse SDK 8.0.0+
- **Android API**: Minimum API level 21 (Android 5.0)
- **Flutter**: Compatible with Flutter 3.35.0+
- **Kotlin**: Compatible with Kotlin 1.8.0+

### Breaking Changes
- **API Changes**: Documented in release notes
- **Migration Guide**: Step-by-step migration instructions
- **Backward Compatibility**: Maintained where possible

---

**Last Updated**: Android Native Layer Documentation v1.0.0  
**Compatible With**: Muse SDK 8.0.0+, Flutter 3.35.0+, Android API 21+

## 🧭 Flows

Below are the main user/app flows initiated from Dart (via `MethodChannel`). For each flow, the Kotlin functions involved are listed as: module; function/method; 1‑sentence description.

### SDK initialization
- FlutterBridge; bind; Sets up method/event channels and routes `INITIALIZE_SDK` to callbacks.
- FlutterBridge.Callbacks; initializeSdk; Entry point invoked from Flutter to initialize the SDK.
- MainActivity; initializeMuseSDK; Validates permissions and delegates initialization to `MuseService`, exposing `MuseManager`.
- MuseService; initialize; Instantiates `MuseManagerAndroid`, sets context/listeners and marks the service initialized.
- MuseService; getMuseManager; Returns the underlying `MuseManagerAndroid` instance for legacy paths.

### Device discovery
- FlutterBridge.Callbacks; startDeviceScan; Entry point from Flutter to start device scanning.
- MainActivity; startDeviceScan; Validates state and calls `MuseService.startScan()`.
- MuseService; startScan; Starts `MuseManager.startListening()`, flips scan state, emits scan status.
- MuseService (MuseListener); museListChanged; Maps devices via `DeviceInfoMapper` and emits discovery event/AppEvent.
- FlutterBridge.Callbacks; stopDeviceScan; Entry point from Flutter to stop device scanning.
- MainActivity; stopDeviceScan; Validates state and calls `MuseService.stopScan()`.
- MuseService; stopScan; Calls `MuseManager.stopListening()`, flips scan state, emits scan status.

### Device connection
- FlutterBridge.Callbacks; connectDevice; Entry from Flutter with `deviceId`.
- MuseService; connect; Gets/creates device, registers listeners, starts async run and connection timeout.
- MuseService; registerDeviceListeners; Registers connection, error, and battery data listeners for the device.
- MuseService (MuseConnectionListener); receiveMuseConnectionPacket; Emits connection status and cancels timeout on CONNECTED.
- MuseService; startConnectionTimeout; Starts watchdog to emit timeout error and cleanup if not connected.
- DeviceRegistry; getOrCreate; Locates device via `MuseManager` and caches it.

### Device disconnection
- FlutterBridge.Callbacks; disconnectDevice; Entry from Flutter with optional `deviceId` (or all).
- MuseService; disconnect; Marks app-initiated, iterates devices and calls `cleanupDevice()`.
- MuseService; cleanupDevice; Emits DISCONNECTED status, unregisters listeners, disconnects device, and removes from registry.
- MuseService; unregisterDeviceListeners; Unregisters connection/error/data listeners for the device.
- MuseService; unregisterDataListeners; Unregisters all data listeners for the device.

### Device reconnection
- MuseService (MuseConnectionListener); receiveMuseConnectionPacket; Detects unexpected DISCONNECTED and emits `CONNECTION_ERROR`.
- MuseService; connect; Re-initiates connection flow for the device when requested again by Flutter.
- MuseService; startConnectionTimeout; Restarts watchdog during new connection attempt.

### Getting device info
- FlutterBridge.Callbacks; getDeviceInfo; Entry from Flutter to fetch info for a device (or first available).
- MuseService; getDeviceInfo; Looks up device and builds a comprehensive map, using battery snapshot if present.
- DeviceInfoMapper; buildComprehensive; Constructs detailed info including firmware/configuration/battery.

### Getting current preset from device
- FlutterBridge.Callbacks; getCurrentPreset; Entry from Flutter to read current preset.
- MuseService; getCurrentPreset; Reads `muse.museConfiguration.preset.name` for the device.

### Setting new preset to device
- FlutterBridge.Callbacks; setPreset; Entry from Flutter with `deviceId` and `presetName`.
- MuseService; setPreset; Converts preset name to `MusePreset`, applies via `muse.setPreset()`.
- MuseService; convertPresetNameToEnum; Safely maps string preset name to enum.

### Battery packets — Register
- MuseService; registerDeviceListeners; Registers a BATTERY listener on connect to track charge percent.
- DataListenerFactory; create; Builds the BATTERY `MuseDataListener` and forwards payloads via handler.

### Battery packets — Unregister
- MuseService; unregisterDeviceListeners; Unregisters BATTERY (and other) listeners for the device.
- MuseService; unregisterDataListeners; Removes all per-type data listeners for the device.

### Battery packets — Process packet
- DataListenerFactory; buildBatteryPayload; Extracts timestamp and `CHARGE_PERCENTAGE_REMAINING` into payload.
- MuseService; registerDeviceListeners (battery handler); Updates `batterySnapshots` and logs snapshot.

### EEG packets — Register
- FlutterBridge.Callbacks; startEeg; Entry from Flutter to start EEG streaming.
- MuseService; startEeg; Registers EEG via `registerTypeForDevices()`.
- MuseService; registerTypeForDevices; Creates and registers EEG listener for target device(s).
- DataListenerFactory; create; Produces EEG listener with typed payload mapping.

### EEG packets — Unregister
- FlutterBridge.Callbacks; stopEeg; Entry from Flutter to stop EEG streaming.
- MuseService; stopEeg; Unregisters EEG via `unregisterTypeForDevices()`.
- MuseService; unregisterTypeForDevices; Iterates devices and removes EEG listeners.
- MuseService; unregisterType; Unregisters EEG listener from a single device.

### EEG packets — Process packet
- DataListenerFactory; wrapEegPayload; Wraps timestamp and channel map for EEG payloads.
- DataListenerFactory; buildEegChannels; Reads EEG and AUX channels into a labeled map.

### PPG packets — Register
- FlutterBridge.Callbacks; startPpg; Entry from Flutter to start PPG streaming.
- MuseService; startPpg; Registers PPG via `registerTypeForDevices()`.
- DataListenerFactory; create; Produces PPG listener with channel conversions.

### PPG packets — Unregister
- FlutterBridge.Callbacks; stopPpg; Entry from Flutter to stop PPG streaming.
- MuseService; stopPpg; Unregisters PPG via `unregisterTypeForDevices()`.

### PPG packets — Process packet
- DataListenerFactory; buildPpgPayload; Builds timestamped IR/RED/AMBIENT values and microamps.

### fNIRS (OPTICS) packets — Register
- FlutterBridge.Callbacks; startFnir; Entry from Flutter to start fNIRS streaming.
- MuseService; startFnir; Registers OPTICS via `registerTypeForDevices()`.
- DataListenerFactory; create; Produces OPTICS listener for optics channels.

### fNIRS (OPTICS) packets — Unregister
- FlutterBridge.Callbacks; stopFnir; Entry from Flutter to stop fNIRS streaming.
- MuseService; stopFnir; Unregisters OPTICS via `unregisterTypeForDevices()`.

### fNIRS (OPTICS) packets — Process packet
- DataListenerFactory; buildOpticsPayload; Iterates `Optics` channels into a timestamped payload.

### EEG quality (IS_GOOD) packets — Register
- FlutterBridge.Callbacks; startEegQuality; Entry from Flutter to start EEG quality measurement.
- MuseService; startEegQuality; Registers IS_GOOD via `registerTypeForDevices()`.

### EEG quality (IS_GOOD) packets — Unregister
- FlutterBridge.Callbacks; stopEegQuality; Entry from Flutter to stop EEG quality measurement.
- MuseService; stopEegQuality; Unregisters IS_GOOD via `unregisterTypeForDevices()`.

### EEG quality (IS_GOOD) packets — Process packet
- DataListenerFactory; buildEegQualityPayload; Converts per-channel values to boolean good-contact flags.

### PPG quality (IS_PPG_GOOD) packets — Register
- FlutterBridge.Callbacks; startPpgQuality; Entry from Flutter to start PPG quality monitoring.
- MuseService; startPpgQuality; Registers IS_PPG_GOOD (and IS_HEART_GOOD) via `registerTypeForDevices()`.

### PPG quality (IS_PPG_GOOD) packets — Unregister
- FlutterBridge.Callbacks; stopPpgQuality; Entry from Flutter to stop PPG quality monitoring.
- MuseService; stopPpgQuality; Unregisters IS_PPG_GOOD (and IS_HEART_GOOD) via `unregisterTypeForDevices()`.

### PPG quality (IS_PPG_GOOD) packets — Process packet
- DataListenerFactory; buildPpgQualityPayload; Maps AMBIENT/IR/RED booleans from packet values.

### Heart quality (IS_HEART_GOOD) packets — Register
- FlutterBridge.Callbacks; startPpgQuality; Entry from Flutter to start PPG/heart quality monitoring.
- MuseService; startPpgQuality; Registers IS_HEART_GOOD via `registerTypeForDevices()`.

### Heart quality (IS_HEART_GOOD) packets — Unregister
- FlutterBridge.Callbacks; stopPpgQuality; Entry from Flutter to stop PPG/heart quality monitoring.
- MuseService; stopPpgQuality; Unregisters IS_HEART_GOOD via `unregisterTypeForDevices()`.

### Heart quality (IS_HEART_GOOD) packets — Process packet
- DataListenerFactory; buildHeartQualityPayload; Produces single-channel boolean quality value with timestamp.

### Artifacts (ARTIFACTS) packets — Register
- FlutterBridge.Callbacks; startArtifacts; Entry from Flutter to start artifact monitoring.
- MuseService; startArtifacts; Registers ARTIFACTS via `registerTypeForDevices()`.
- DataListenerFactory; create; Produces listener that routes artifact packets via `receiveMuseArtifactPacket`.

### Artifacts (ARTIFACTS) packets — Unregister
- FlutterBridge.Callbacks; stopArtifacts; Entry from Flutter to stop artifact monitoring.
- MuseService; stopArtifacts; Unregisters ARTIFACTS via `unregisterTypeForDevices()`.

### Artifacts (ARTIFACTS) packets — Process packet
- DataListenerFactory; buildArtifactPayload; Emits headbandOn/blink/jawClench flags with timestamp.

### Band powers packets — Register
- FlutterBridge.Callbacks; startBandPowers; Entry from Flutter to start band power metrics.
- MuseService; startBandPowers; Registers all 15 ALPHA/BETA/DELTA/GAMMA/THETA ABSOLUTE/RELATIVE/SCORE types.
- DataListenerFactory; create; Produces listeners that wrap band power values using EEG payload wrapper.

### Band powers packets — Unregister
- FlutterBridge.Callbacks; stopBandPowers; Entry from Flutter to stop band power metrics.
- MuseService; stopBandPowers; Unregisters all 15 band power packet types.

### Band powers packets — Process packet
- DataListenerFactory; wrapEegPayload; Wraps timestamp and band power channel map for each type.

### EEG‑derived packets (NOTCH_FILTERED_EEG, VARIANCE_EEG, VARIANCE_NOTCH_FILTERED_EEG) — Register
- FlutterBridge.Callbacks; startEegDerived; Entry from Flutter to start EEG‑derived metrics.
- MuseService; startEegDerived; Registers the three EEG‑derived packet types.

### EEG‑derived packets (NOTCH_FILTERED_EEG, VARIANCE_EEG, VARIANCE_NOTCH_FILTERED_EEG) — Unregister
- FlutterBridge.Callbacks; stopEegDerived; Entry from Flutter to stop EEG‑derived metrics.
- MuseService; stopEegDerived; Unregisters the three EEG‑derived packet types.

### EEG‑derived packets — Process packet
- DataListenerFactory; wrapEegPayload; Wraps timestamp and derived EEG channel map.

### HSI precision packets — Register
- FlutterBridge.Callbacks; startHsiPrecision; Entry from Flutter to start HSI precision monitoring.
- MuseService; startHsiPrecision; Registers HSI_PRECISION via `registerTypeForDevices()`.

### HSI precision packets — Unregister
- FlutterBridge.Callbacks; stopHsiPrecision; Entry from Flutter to stop HSI precision monitoring.
- MuseService; stopHsiPrecision; Unregisters HSI_PRECISION via `unregisterTypeForDevices()`.

### HSI precision packets — Process packet
- DataListenerFactory; buildHsiPrecisionPayload; Maps EEG channels to `HsiPrecision` enum names with timestamp.

### QUANTIZATION packets — Register
- FlutterBridge.Callbacks; startQuantization; Entry from Flutter to start QUANTIZATION stream.
- MuseService; startQuantization; Registers QUANTIZATION via `registerTypeForDevices()`.

### QUANTIZATION packets — Unregister
- FlutterBridge.Callbacks; stopQuantization; Entry from Flutter to stop QUANTIZATION stream.
- MuseService; stopQuantization; Unregisters QUANTIZATION via `unregisterTypeForDevices()`.

### QUANTIZATION packets — Process packet
- DataListenerFactory; wrapEegPayload; Wraps timestamp and channel map for QUANTIZATION data.
