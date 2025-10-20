# iOS Muse App Package

This document provides a comprehensive overview of the iOS Muse app package, including architecture, module roles, data flow, and setup instructions.

## 📋 **Package Overview**

The iOS Muse app is a **Flutter app with native iOS platform code** that interfaces with the Muse brain-sensing headband SDK. The Swift code acts as a bridge between the Flutter UI (Dart) and the native iOS Muse SDK, providing device discovery, connection management, and real-time data streaming capabilities.

### **Architecture Summary**

```
Flutter UI (Dart)
    ↓
FlutterBridge (Swift) - Communication layer
    ↓
AppDelegate (Swift) - Public API facade
    ↓
MuseChannelHandler (Swift) - Request routing
    ↓
MuseService (Swift) - Core business logic
    ↓
Muse SDK (Native iOS Framework)
```

## 🏗️ **Module Overview & Roles**

### **Core Communication Layer**

| Module | Role | Responsibility |
|--------|------|----------------|
| **`AppDelegate.swift`** | **Public API Facade** | Single entry point for Flutter; validates state and delegates operations |
| **`FlutterBridge.swift`** | **Communication Router** | Handles Flutter method calls, argument parsing, and event emission |

### **Service Layer**

| Module | Role | Responsibility |
|--------|------|----------------|
| **`MuseChannelHandler.swift`** | **Request Router** | Routes requests from AppDelegate to appropriate services |
| **`MuseService.swift`** | **Core Business Logic** | Manages device discovery, connection, data streaming, and Muse SDK operations |

### **Data Management Layer**

| Module | Role | Responsibility |
|--------|------|----------------|
| **`DeviceRegistry.swift`** | **Device Storage** | Centralized device instance management and retrieval |
| **`DeviceInfoMapper.swift`** | **Data Transformation** | Converts Muse SDK objects to Flutter-compatible data structures |

### **Event Handling Layer**

| Module | Role | Responsibility |
|--------|------|----------------|
| **`DataListenerFactory.swift`** | **Listener Creation** | Creates data listeners for different signal types (EEG, PPG, etc.) |
| **`ConnectionListenerAdapter.swift`** | **Connection Events** | Handles device connection/disconnection events |
| **`ErrorListenerAdapter.swift`** | **Error Handling** | Manages error events from the Muse SDK |
| **`ConnectionListenerFactory.swift`** | **Connection Listener Factory** | Factory for creating connection listeners with custom handlers |
| **`ErrorListenerFactory.swift`** | **Error Listener Factory** | Factory for creating error listeners with custom handlers |
| **`MuseListenerAdapter.swift`** | **Device Discovery Listener** | Handles device discovery events from Muse SDK |

### **Event System Layer**

| Module | Role | Responsibility |
|--------|------|----------------|
| **`AppEvent.swift`** | **Event Type Definitions** | Defines typed event structures for type-safe event handling |
| **`EventPayloadMapper.swift`** | **Event Serialization** | Maps typed events to Flutter-compatible payload format |

### **Data Models Layer**

| Module | Role | Responsibility |
|--------|------|----------------|
| **`DeviceInfo.swift`** | **Device Data Model** | Represents a Muse device with all its properties and metadata |

### **Supporting Modules**

| Module | Role | Responsibility |
|--------|------|----------------|
| **`PermissionManager.swift`** | **Permission Handling** | Manages iOS Bluetooth and device permissions |
| **`Constants.swift`** | **Configuration** | Centralized constants, error codes, and configuration values |
| **`MuseLogger.swift`** | **Logging** | Unified logging system for debugging and monitoring |
| **`MainThread.swift`** | **Threading** | Ensures UI updates happen on the main thread |

## 🔄 **Data Flow & Control Flow**

### **1. Flutter → Native Communication**

```
Flutter calls method (e.g., "initializeSDK")
    ↓
FlutterBridge.handleMethodCall() receives the call
    ↓
FlutterBridge routes to AppDelegate.initializeMuseSDK()
    ↓
AppDelegate validates permissions and state
    ↓
AppDelegate delegates to MuseChannelHandler.initializeMuseService()
    ↓
MuseChannelHandler delegates to MuseService.initialize()
    ↓
MuseService initializes the Muse SDK
    ↓
Result flows back up the chain to Flutter
```

### **2. Device Discovery Flow**

```
Flutter calls "startDeviceScan"
    ↓
AppDelegate.startDeviceScan() validates state
    ↓
MuseService.startScan() calls museManager.startListening()
    ↓
Muse SDK discovers devices and calls MuseListenerAdapter
    ↓
MuseListenerAdapter emits "deviceDiscovery" events
    ↓
FlutterBridge.emit() sends events to Flutter
    ↓
Flutter UI updates with discovered devices
```

### **3. Device Connection Flow**

```
Flutter calls "connectDevice" with deviceId
    ↓
AppDelegate.connectDevice() validates state
    ↓
MuseService.connect() gets device from DeviceRegistry
    ↓
MuseService registers connection and error listeners
    ↓
Muse SDK attempts connection via muse.runAsynchronously()
    ↓
ConnectionListenerAdapter handles connection events
    ↓
Events are emitted back to Flutter via FlutterBridge
```

### **4. Data Streaming Flow**

```
Flutter calls "startEeg" with deviceId
    ↓
MuseService.startEeg() registers data listener for EEG signals
    ↓
DataListenerFactory creates listener for .eeg packet type
    ↓
Muse SDK streams EEG data to the listener
    ↓
DataListenerAdapter processes the data packet
    ↓
MuseService.handleDataPacket() emits "dataPacket" event
    ↓
FlutterBridge.emit() sends data to Flutter
    ↓
Flutter UI displays real-time EEG data
```

## 📱 **Detailed Module Descriptions**

### **AppDelegate.swift - The Public API Facade**

**Purpose**: Provides a clean, high-level API that Flutter directly calls.

**Key Characteristics**:
- **Single Responsibility**: Each method does one specific operation
- **State Validation**: Always checks if SDK is initialized before operations
- **Error Handling**: Provides consistent error responses with proper error codes
- **Delegation**: Routes requests to the appropriate service layer
- **No Business Logic**: Contains no complex Muse SDK operations

**Public Methods**:
```swift
func initializeMuseSDK(result: @escaping FlutterResult)
func startDeviceScan(result: @escaping FlutterResult)
func stopDeviceScan(result: @escaping FlutterResult)
func connectDevice(deviceId: String, result: @escaping FlutterResult)
func disconnectDevice(deviceId: String?, result: @escaping FlutterResult)
func getDeviceInfo(deviceId: String?, result: @escaping FlutterResult)
func getAllDeviceInfo(result: @escaping FlutterResult)
func getCurrentPreset(deviceId: String?, result: @escaping FlutterResult)
func setPreset(deviceId: String?, presetName: String?, result: @escaping FlutterResult)
```

### **FlutterBridge.swift - The Communication Router**

**Purpose**: Handles low-level communication between Flutter and native code.

**Key Characteristics**:
- **Method Routing**: Routes Flutter method calls to the right handler
- **Argument Parsing**: Extracts and validates parameters from Flutter calls
- **Event Emission**: Sends events back to Flutter via event channels
- **Protocol Implementation**: Implements `FlutterStreamHandler` for event streaming
- **Fallback Logic**: Has fallback mechanisms when AppDelegate isn't available

**Key Methods**:
```swift
private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult)
public func emit(type: String, data: [String: Any])
public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
```

### **MuseService.swift - The Core Business Logic**

**Purpose**: Manages all Muse device operations and SDK interactions.

**Key Characteristics**:
- **Device Management**: Handles device discovery, connection, and disconnection
- **Data Streaming**: Manages real-time data streaming for various signal types
- **Listener Management**: Registers and unregisters data listeners
- **State Tracking**: Maintains initialization, scanning, and connection states
- **Event Emission**: Emits events for device discovery, connection status, and data packets

**Key Methods**:
```swift
public func initialize() -> Bool
public func startScan() -> Bool
public func stopScan() -> Bool
public func connect(deviceId: String) -> Bool
public func disconnect(deviceId: String?) -> Bool
public func startEeg(deviceId: String?) -> Bool
public func startPpg(deviceId: String?) -> Bool
public func startEegQuality(deviceId: String?) -> Bool
```

### **DeviceRegistry.swift - Device Storage Management**

**Purpose**: Centralized management of Muse device instances.

**Key Characteristics**:
- **Device Storage**: Stores and retrieves Muse device instances by ID
- **Connection Tracking**: Tracks device connection states
- **Device Creation**: Creates new device instances when needed
- **Registry Management**: Provides methods to add, remove, and query devices

**Key Methods**:
```swift
func get(_ deviceId: String) -> IXNMuse?
func put(_ deviceId: String, muse: IXNMuse)
func remove(_ deviceId: String) -> IXNMuse?
func getOrCreate(_ deviceId: String) -> IXNMuse?
func keys() -> Set<String>
```

### **DeviceInfoMapper.swift - Data Transformation**

**Purpose**: Converts Muse SDK objects to Flutter-compatible data structures.

**Key Characteristics**:
- **Data Mapping**: Converts Muse device objects to dictionaries
- **Model Conversion**: Maps Muse model enums to string representations
- **State Conversion**: Converts connection states to Flutter-compatible strings
- **Comprehensive Info**: Builds detailed device information for Flutter consumption

**Key Methods**:
```swift
static func build(_ muse: IXNMuse, includeExtendedInfo: Bool = false) -> [String: Any]
static func buildComprehensive(_ muse: IXNMuse, batterySnapshot: Double? = nil) -> [String: Any]
```

### **DeviceInfo.swift - Device Data Model**

**Purpose**: Represents a Muse device with all its properties and metadata.

**Key Characteristics**:
- **Immutable Data Model**: All properties are read-only after initialization
- **Flutter Serialization**: Provides `toMap()` method for Flutter communication
- **Comprehensive Properties**: Includes ID, name, address, connection state, signal strength, firmware info
- **Optional Metadata**: Handles optional fields like battery level and firmware version

**Key Properties**:
```swift
let id: String
let name: String
let address: String
let isConnected: Bool
let connectionState: String
let rssi: Int32
let model: String?
let firmwareVersion: String?
let batteryLevel: Int?
let lastSeen: Int64
let isPaired: Bool?
```

### **AppEvent.swift - Event Type Definitions**

**Purpose**: Defines typed event structures for type-safe event handling.

**Key Characteristics**:
- **Sealed Interface**: `AppEvent` protocol defines all possible event types
- **Type Safety**: Each event type has its own struct with specific properties
- **Structured Data**: Events contain well-defined data structures
- **Timestamp Support**: Most events include automatic timestamp generation

**Event Types**:
```swift
public struct PermissionStatus: AppEvent
public struct ScanStatus: AppEvent
public struct DeviceDiscovery: AppEvent
public struct ConnectionStatus: AppEvent
public struct Error: AppEvent
public struct DataPacket: AppEvent
```

### **EventPayloadMapper.swift - Event Serialization**

**Purpose**: Maps typed events to the exact Dart payload shapes consumed by the Flutter app.

**Key Characteristics**:
- **Type-Safe Mapping**: Converts Swift event structs to Flutter-compatible dictionaries
- **Consistent Format**: Ensures all events follow the same payload structure
- **Helper Methods**: Provides convenience methods for common event mappings
- **Flutter Compatibility**: Outputs data in the exact format expected by Flutter

**Key Methods**:
```swift
static func mapToFlutterPayload(_ event: AppEvent) -> [String: Any]
static func mapDeviceDiscovery(devices: [DeviceInfo], scanActive: Bool) -> [String: Any]
static func mapScanStatus(status: String, message: String) -> [String: Any]
static func mapConnectionStatus(deviceInfo: [String: Any]) -> [String: Any]
static func mapError(type: String, error: String, details: String? = nil, deviceId: String? = nil) -> [String: Any]
static func mapDataPacket(deviceId: String, type: String, payload: [String: Any], timestamp: Int64? = nil) -> [String: Any]
```

### **ConnectionListenerFactory.swift - Connection Listener Factory**

**Purpose**: Factory for creating connection listeners with custom handlers.

**Key Characteristics**:
- **Factory Pattern**: Provides a clean way to create connection listeners
- **Custom Handlers**: Allows custom connection status change handlers
- **Type Safety**: Uses type aliases for handler function signatures
- **Encapsulation**: Hides the private implementation details

**Key Methods**:
```swift
public static func create(deviceId: String, onStatus: @escaping ConnectionStatusHandler) -> IXNMuseConnectionListener
```

### **ErrorListenerFactory.swift - Error Listener Factory**

**Purpose**: Factory for creating error listeners with custom handlers.

**Key Characteristics**:
- **Factory Pattern**: Provides a clean way to create error listeners
- **Custom Handlers**: Allows custom error handling logic
- **Type Safety**: Uses type aliases for handler function signatures
- **Error Processing**: Handles Muse SDK error objects and extracts relevant information

**Key Methods**:
```swift
public static func create(deviceId: String, onError: @escaping ErrorHandler) -> IXNMuseErrorListener
```

### **MuseListenerAdapter.swift - Device Discovery Listener**

**Purpose**: Handles device discovery events from the Muse SDK.

**Key Characteristics**:
- **Discovery Management**: Responds to Muse SDK device list changes
- **Immediate Emission**: Ensures devices appear during scanning, not just when scan stops
- **Device Processing**: Converts discovered devices to Flutter-compatible format
- **State Tracking**: Tracks scanning state for proper event emission

**Key Methods**:
```swift
func museListChanged()
```

### **HsiPrecision.swift - Headband Fit Quality**

**Purpose**: Represents the precision level of headband fit quality (HSI_PRECISION).

**Key Characteristics**:
- **Enum-Based**: Uses Swift enum for type-safe headband fit quality levels
- **SDK Mapping**: Maps libmuse SDK values (1=good, 2=mediocre, 4=poor) to readable enum cases
- **Conversion Function**: Provides utility function to convert Int values to enum
- **Comprehensive Coverage**: Handles all possible values including unknown cases

**Key Components**:
```swift
public enum HsiPrecision: String, CaseIterable {
    case GOOD = "GOOD"
    case MEDIOCRE = "MEDIOCRE"
    case POOR = "POOR"
    case UNKNOWN = "UNKNOWN"
}

public func hsiPrecisionFromInt(_ intValue: Int) -> HsiPrecision
```

## 🔧 **Key iOS Development Concepts**

### **Protocols and Delegates**
- **Protocols** define contracts that classes must implement
- **Delegates** allow objects to communicate without tight coupling
- `MuseService` implements `Callbacks` protocol
- `FlutterBridge` implements `EventEmitter` protocol

### **Optionals and Guard Statements**
- **Optionals** (`String?`) can be `nil` or contain a value
- **Guard statements** safely unwrap optionals and return early on failure
- Prevents crash-prone code and provides clear error handling

### **Closures and Callbacks**
- **Closures** are anonymous functions used for callbacks
- `[weak self]` prevents memory leaks in closures
- Used extensively for event handling and data processing

### **Error Handling**
- **Do-catch blocks** handle errors gracefully
- **Try** marks operations that might fail
- **Catch** handles any errors that occur

### **Memory Management**
- **Weak references** prevent retain cycles
- **Strong references** keep objects alive
- Critical for preventing memory leaks in iOS apps

## 🚀 **Setup Instructions**

### 1. Open the Xcode Workspace

```bash
cd /path/to/muse_app/ios
open Runner.xcworkspace
```

**Important**: Always use `Runner.xcworkspace`, not `Runner.xcodeproj`. The workspace includes CocoaPods dependencies.

### 2. Add Custom Swift Files to Xcode

**Right-click on "Runner" in Xcode Project Navigator → "Add Files to 'Runner'"**

Navigate to: `/path/to/muse_app/ios/Runner/`

**Add these items (select multiple with Cmd+click):**
- `bridge/` folder
- `muse/` folder  
- `permissions/` folder
- `config/` folder
- `utils/` folder
- `MuseChannelHandler.swift` (individual file)

**Options to select:**
- ✅ **"Add to target: Runner"** (checked)
- ✅ **"Create groups"** (selected, NOT "Create folder references")
- ❌ **"Copy items if needed"** (unchecked - files are already in the right location)

### 3. Add Muse SDK Framework

**Right-click on "Runner" in Xcode Project Navigator → "Add Files to 'Runner'"**

Navigate to: `/path/to/muse_app/ios/`

**Add this item:**
- `Muse.framework/` folder

**Options to select:**
- ✅ **"Add to target: Runner"** (checked)
- ✅ **"Create groups"** (selected)
- ❌ **"Copy items if needed"** (unchecked)

### 4. Configure Frameworks, Libraries, and Embedded Content

1. **Select the "Runner" project** (blue icon at the top of Project Navigator)
2. **Select the "Runner" target** (under TARGETS)
3. **Go to "General" tab**
4. **Scroll down to "Frameworks, Libraries, and Embedded Content" section**

**Add the following frameworks:**

#### Required System Frameworks:
- `CoreBluetooth.framework` - **Embed & Sign**
- `AudioToolbox.framework` - **Do Not Embed**
- `AVFoundation.framework` - **Do Not Embed**
- `CoreAudioTypes.framework` - **Do Not Embed**

#### Muse SDK Framework:
- `Muse.framework` - **Embed & Sign**

**To add frameworks:**
1. Click the **"+"** button
2. Select the framework from the list
3. Click **"Add"**
4. Set the **Embed** option as specified above

### 5. Configure Build Phases

1. **Select the "Runner" target**
2. **Go to "Build Phases" tab**
3. **Expand "Link Binary With Libraries"**

**Ensure these libraries are present:**
- `CoreBluetooth.framework`
- `AudioToolbox.framework`
- `AVFoundation.framework`
- `CoreAudioTypes.framework`
- `Muse.framework`

**If any are missing:**
1. Click the **"+"** button
2. Select the framework
3. Click **"Add"**

### 6. Verify Project Structure

After setup, you should see this structure in Xcode Project Navigator:

```
Runner/
├── AppDelegate.swift (existing)
├── Info.plist (existing)
├── Assets.xcassets/ (existing)
├── Base.lproj/ (existing)
├── bridge/ (NEW)
│   ├── FlutterBridge.swift
│   ├── EventEmitter.swift
│   └── events/
│       ├── AppEvent.swift
│       └── EventPayloadMapper.swift
├── muse/ (NEW)
│   ├── MuseService.swift
│   ├── DeviceRegistry.swift
│   ├── DeviceInfoMapper.swift
│   ├── DeviceInfo.swift
│   └── listeners/
│       ├── DataListenerFactory.swift
│       ├── ConnectionListenerAdapter.swift
│       ├── ConnectionListenerFactory.swift
│       ├── ErrorListenerAdapter.swift
│       ├── ErrorListenerFactory.swift
│       └── MuseListenerAdapter.swift
├── permissions/ (NEW)
│   └── PermissionManager.swift
├── config/ (NEW)
│   ├── Constants.swift
│   └── HsiPrecision.swift
├── utils/ (NEW)
│   ├── MainThread.swift
│   └── MuseLogger.swift
├── MuseChannelHandler.swift (NEW)
└── Muse.framework/ (NEW - SDK)
```

### 7. What NOT to Add

**Do NOT add these (they're already in Xcode or shouldn't be added):**
- `Flutter/` folder (Flutter framework - already managed)
- `Pods/` folder (CocoaPods dependencies - already managed)
- `Runner.xcodeproj/` (Xcode project file)
- `Runner.xcworkspace/` (Xcode workspace file)
- `RunnerTests/` (Test files - separate target)
- `AppDelegate.swift` (already in Xcode)
- `Info.plist` (already in Xcode)
- `Assets.xcassets/` (already in Xcode)
- `Base.lproj/` (already in Xcode)
- `GeneratedPluginRegistrant.h/m` (Flutter-generated)
- `Runner-Bridging-Header.h` (already in Xcode)

## Framework Configuration Details

### CoreBluetooth.framework
- **Purpose**: Required for Bluetooth communication with Muse devices
- **Embed**: **Yes** - Required for Muse SDK functionality
- **Build Phase**: Link Binary With Libraries

### AudioToolbox.framework
- **Purpose**: Audio processing capabilities
- **Embed**: **No** - System framework
- **Build Phase**: Link Binary With Libraries

### AVFoundation.framework
- **Purpose**: Audio/Video framework support
- **Embed**: **No** - System framework
- **Build Phase**: Link Binary With Libraries

### CoreAudioTypes.framework
- **Purpose**: Core Audio type definitions
- **Embed**: **No** - System framework
- **Build Phase**: Link Binary With Libraries

### Muse.framework
- **Purpose**: Muse SDK for EEG device communication
- **Embed**: **Yes** - Custom framework, must be embedded
- **Build Phase**: Link Binary With Libraries

## Troubleshooting

### Common Issues:

1. **"Cannot find type" errors**: Ensure all Swift classes are marked as `public`
2. **"Multiple commands produce Info.plist"**: Remove duplicate Info.plist references
3. **"Framework not found"**: Verify Muse.framework is properly added and embedded
4. **Build failures**: Clean build folder (Product → Clean Build Folder)

### Clean Build:
```bash
cd /path/to/muse_app
flutter clean
flutter pub get
```

Then in Xcode: Product → Clean Build Folder (Cmd+Shift+K)

## 🎯 **Key Takeaways**

- **Flutter directly uses only `AppDelegate.swift`** - all other modules are internal implementation
- **Layered architecture** provides clean separation of concerns
- **Protocol-based design** enables flexible and testable code
- **Memory management** is critical for iOS app stability
- **Error handling** prevents crashes and provides user feedback
- **Event-driven architecture** enables real-time data streaming