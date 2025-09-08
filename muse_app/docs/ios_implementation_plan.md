# iOS Implementation Plan for Muse SDK Integration

## Overview

This document outlines the comprehensive plan to implement the iOS native bridge for the Muse EEG Flutter application. The implementation will integrate the Muse iOS SDK 8.0.0 with Flutter platform channels to provide seamless device discovery, connection management, and real-time data streaming capabilities.

## Goals

- Implement iOS native bridge using Muse SDK (8.0.0) and Flutter platform channels
- Mirror Android/Dart method and event names for complete platform parity
- Provide robust, testable, and maintainable code with clear separation of concerns
- Support all signal types: EEG, PPG, fNIRS, quality metrics, and artifacts
- Handle device lifecycle, connection management, and error recovery

## Architecture

### Platform Channels
- **MethodChannel**: `muse_methods` - Handles all Flutter-to-native method calls
- **EventChannel**: `muse_events` - Streams real-time data from native to Flutter
  - **Multiplexed Topics**: `deviceDiscovery`, `connectionStatus`, `eegData`, `ppgData`, `fnirData`, `errorEvents`, `artifacts`, `eegQuality`, `ppgQuality`, `fnirQuality`

### Core Components
- **MusePlugin**: Flutter plugin bridge implementing `FlutterPlugin` and `FlutterStreamHandler`
- **MuseBridge**: Singleton wrapper for Muse SDK objects and listeners
- **DTO Models**: Data transfer objects for serialization between native and Dart

## Files to Add/Modify

### New Files
```
ios/Runner/
├── MusePlugin.swift              # Main Flutter plugin implementation
├── MuseBridge.swift              # Muse SDK wrapper and lifecycle management
└── Models/
    ├── MuseDeviceDTO.swift       # Device serialization
    ├── MuseStatusDTO.swift       # Connection status serialization
    └── MuseDataDTO.swift         # Data packet serialization
```

### Modified Files
- `ios/Runner/Runner-Bridging-Header.h` - Add Muse SDK imports
- `ios/Runner/AppDelegate.swift` - Register MusePlugin

## Implementation Details

### 1. SDK Initialization

**Method**: `initializeSDK`

**Implementation**:
```swift
func initializeSDK() -> Bool {
    // Optional: create an event loop bound to the current run loop
    _ = IXNRunEventLoop(runLoop: RunLoop.current)

    // Configure logging (optional)
    IXNLogManager.instance()?.setMinimumSeverity(.info)

    // Initialize manager and set museListener for discovery callbacks
    museManager = IXNMuseManagerIos.sharedManager()
    museManager?.museListener = self

    return true
}
```

**Key Points**:
- Use `IXNRunEventLoop(runLoop:)` if you need an explicit event loop; otherwise `runAsynchronously()` manages threading for connections
- Configure logging via `IXNLogManager.instance()?.setMinimumSeverity(...)`
- Initialize `IXNMuseManagerIos.sharedManager()` and assign `museListener`

### 2. Device Discovery

**Methods**: `startDeviceScan`, `stopDeviceScan`

**Implementation**:
```swift
func startDeviceScan() {
    // Set muse listener for device updates (property on iOS)
    museManager?.museListener = self

    // Start listening for devices
    museManager?.startListening()
}

func stopDeviceScan() {
    museManager?.stopListening()
    // Optionally clear the listener when not scanning
    // museManager?.museListener = nil
}
```

**Event Stream**: `deviceDiscovery`
- Maps `IXNMuse` objects to Dart `MuseDevice` format
- Includes device ID, name, model, and RSSI

### 3. Connection Management (Android parity)

**Methods**: `connectDevice(deviceId)`, `disconnectDevice()`

**Principle**: Connect does NOT start any data listeners or streaming, matching Android. It only establishes the connection and emits connection status.

**Implementation**:
```swift
func connectDevice(deviceId: String) {
    // Find device in muse list
    guard let device = findDevice(by: deviceId) else {
        sendError("Device not found: \(deviceId)")
        return
    }

    // Register only connection and error listeners
    device.registerConnectionListener(self)
    device.registerErrorListener(self)

    // Start connection (threading handled by SDK)
    device.runAsynchronously()
}

func disconnectDevice() {
    currentMuse?.disconnect()
    // Listener cleanup is handled on DISCONNECTED in the connection listener
}
```

**Event Stream**: `connectionStatus`
- Maps `IXNConnectionState` to Dart `MuseStatus` format
- Handles CONNECTED, CONNECTING, DISCONNECTED, NEEDS_UPDATE, NEEDS_LICENSE states

### 4. Data Streaming (Android parity)

#### Base Streaming (master toggle)
**Methods**: `startDataStream`, `stopDataStream`
- Call `currentMuse?.enableDataTransmission(true|false)` to start/pause data transfer at the transport level
- Does NOT register per-packet listeners; those are controlled by the per-signal methods below

#### Per-Signal Controls (register/unregister listeners)
Register listeners only when the app explicitly asks to start a signal. Unregister on stop. This mirrors Android behavior where listeners are attached on demand.

**EEG Streaming**:
```swift
func startEeg(deviceId: String) {
    currentMuse?.registerDataListener(self, type: .eeg)
}

func stopEeg(deviceId: String) {
    currentMuse?.unregisterDataListener(self, type: .eeg)
}
```

**PPG Streaming**:
```swift
func startPpg(deviceId: String) {
    currentMuse?.registerDataListener(self, type: .ppg)
    // Optionally also register quality listeners if desired by the caller
}

func stopPpg(deviceId: String) {
    currentMuse?.unregisterDataListener(self, type: .ppg)
}
```

**fNIRS Streaming (Optics)**:
```swift
func startFnir(deviceId: String) {
    currentMuse?.registerDataListener(self, type: .optics)
}

func stopFnir(deviceId: String) {
    currentMuse?.unregisterDataListener(self, type: .optics)
}
```

#### Quality Metrics
```swift
func startEegQuality(deviceId: String) {
    currentMuse?.registerDataListener(self, type: .isGood)
}

func stopEegQuality(deviceId: String) {
    currentMuse?.unregisterDataListener(self, type: .isGood)
}

func startPpgQuality(deviceId: String) {
    currentMuse?.registerDataListener(self, type: .isPpgGood)
    currentMuse?.registerDataListener(self, type: .isHeartGood)
}

func stopPpgQuality(deviceId: String) {
    currentMuse?.unregisterDataListener(self, type: .isPpgGood)
    currentMuse?.unregisterDataListener(self, type: .isHeartGood)
}

func startFnirQuality(deviceId: String) {
    // No separate quality packet type for optics; handled in app logic if needed
}

func stopFnirQuality(deviceId: String) {
}
```

#### Artifacts
```swift
func startArtifacts(deviceId: String) {
    currentMuse?.registerDataListener(self, type: .artifacts)
}

func stopArtifacts(deviceId: String) {
    currentMuse?.unregisterDataListener(self, type: .artifacts)
}
```

### 5. Event Channel Multiplexing

**Implementation Strategy**:
```swift
func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    guard let topic = arguments as? String else {
        return FlutterError(code: "INVALID_ARGUMENT", message: "Topic required", details: nil)
    }
    
    switch topic {
    case "deviceDiscovery":
        deviceDiscoverySink = events
    case "connectionStatus":
        connectionStatusSink = events
    case "eegData":
        eegDataSink = events
    case "ppgData":
        ppgDataSink = events
    case "fnirData":
        fnirDataSink = events
    case "errorEvents":
        errorEventsSink = events
    case "artifacts":
        artifactsSink = events
    case "eegQuality":
        eegQualitySink = events
    case "ppgQuality":
        ppgQualitySink = events
    case "fnirQuality":
        fnirQualitySink = events
    default:
        return FlutterError(code: "UNKNOWN_TOPIC", message: "Unknown event topic: \(topic)", details: nil)
    }
    
    return nil
}
```

### 6. Data Mapping

#### Device Information
```swift
struct MuseDeviceDTO {
    let id: String        // MAC address or device identifier
    let name: String      // Device name
    let model: String     // Device model (MU_05, MU_06, MS_03)
    let rssi: Int?        // Signal strength
}
```

#### Connection Status
```swift
struct MuseStatusDTO {
    let state: String     // "connected", "connecting", "disconnected", "needs_update"
    let message: String?  // Optional status message
}
```

#### Data Packets
```swift
struct MuseDataDTO {
    let type: String      // "eeg", "ppg", "fnir", "artifacts", "quality"
    let timestamp: Int64  // Unix timestamp in milliseconds
    let channel: String?  // Channel identifier (for EEG)
    let values: [Double]  // Data values
}
```

### 7. Error Handling

**Error Mapping**:
```swift
struct MuseErrorDTO {
    let code: String      // Error code
    let message: String   // Human-readable error message
}
```

**Common Error Scenarios**:
- Device not found during connection
- Bluetooth permissions denied
- Connection timeout
- Data transmission failures
- SDK initialization errors

### 8. Thread Safety

**Implementation**:
```swift
private let museQueue = DispatchQueue(label: "com.muse.bridge", qos: .userInitiated)

func performMuseOperation(_ operation: @escaping () -> Void) {
    museQueue.async {
        operation()
    }
}
```

**Key Points**:
- All Muse SDK operations on dedicated serial queue
- Flutter event dispatch on main queue
- Thread-safe listener management

### 9. Lifecycle Management

**App Lifecycle Events**:
```swift
func applicationDidEnterBackground() {
    // Pause data streaming if needed
    // Maintain connection for background operation
}

func applicationWillTerminate() {
    // Clean disconnect
    // Remove all listeners
    // Stop event loop
}
```

**Connection Lifecycle**:
- Register listeners on connect
- Remove listeners on disconnect
- Handle reconnection scenarios
- Manage device state transitions

## Permissions and Configuration

### Info.plist (Already Configured)
```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>This app needs Bluetooth to connect to Muse EEG devices</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>This app needs Bluetooth to connect to Muse EEG devices</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs location access to scan for nearby Bluetooth devices</string>
```

### Optional: Background Modes
If background operation is required:
```xml
<key>UIBackgroundModes</key>
<array>
    <string>bluetooth-central</string>
</array>
```

## Known SDK Issues and Workarounds

### 1. Post-Disconnection Packet Processing
**Issue**: SDK continues processing packets after disconnection, causing "strange type: 0" errors.

**Workaround**:
- Ignore packets after DISCONNECTED notification
- Wait ~1 second before reconnecting
- Implement proper state management

### 2. Thread Safety with runAsynchronously()
**Issue**: Race condition when calling `runAsynchronously()` on different threads.

**Workaround**:
- Always call on the same thread
- Use serial queue for all SDK operations
- Proper synchronization around connection state

### 3. Quality Packet Access
**Issue**: Accessing quality data incorrectly can cause crashes.

**Workaround**:
- Use `.values()` method for quality packets
- Validate packet types before accessing data
- Handle missing or invalid data gracefully

## Testing Strategy

### Unit Tests
- Plugin initialization and channel registration
- Data serialization/deserialization
- Error handling scenarios
- Event multiplexing behavior

### Integration Tests
- Device discovery flow
- Connection/disconnection cycle
- Data streaming validation
- Error recovery scenarios

### Manual Testing
- Real device connection and data streaming
- Multiple device scenarios
- Background/foreground transitions
- Long-running sessions

## Rollout Plan

### Phase 1: Foundation (Week 1)
1. Create `MusePlugin.swift` with channel registration
2. Implement `MuseBridge.swift` with basic SDK integration
3. Add DTO models for data serialization
4. Update `AppDelegate.swift` to register plugin
5. Verify app builds and runs

### Phase 2: Core Functionality (Week 2)
1. Implement SDK initialization
2. Add device scanning with discovery events
3. Implement connection/disconnection
4. Add connection status events
5. Test basic device interaction

### Phase 3: Data Streaming (Week 3)
1. Implement `startDataStream/stopDataStream` (master toggle)
2. Add per-signal listener registration for EEG
3. Add per-signal listener registration for PPG
4. Add per-signal listener registration for fNIRS (optics)
5. Implement quality metrics and artifact listeners (on-demand)

### Phase 4: Polish and Reliability (Week 4)
1. Comprehensive error handling
2. Thread safety improvements
3. Memory management optimization
4. Performance tuning
5. Documentation and testing

## Method Mapping

### Required Methods (Must Match Dart/Android)
```
initializeSDK
startDeviceScan
stopDeviceScan
connectDevice
disconnectDevice
startDataStream
stopDataStream
startEeg
stopEeg
startPpg
stopPpg
startFnir
stopFnir
startEegQuality
stopEegQuality
startPpgQuality
stopPpgQuality
startFnirQuality
stopFnirQuality
startArtifacts
stopArtifacts
```

### Event Topics
```
deviceDiscovery
connectionStatus
eegData
ppgData
fnirData
errorEvents
artifacts
eegQuality
ppgQuality
fnirQuality
```

## Build Configuration

### Framework Integration
- Ensure `Muse.framework` is embedded and signed
- Add to "Embed Frameworks" build phase
- Verify framework is included in app bundle

### Bridging Header
```objc
// Runner-Bridging-Header.h
#import <Muse/Muse.h>
// Or specific headers:
#import <Muse/IXNMuseManagerIos.h>
#import <Muse/IXNMuse.h>
#import <Muse/IXNMuseListener.h>
#import <Muse/IXNMuseConnectionListener.h>
#import <Muse/IXNMuseDataListener.h>
#import <Muse/IXNMuseErrorListener.h>
```

### Minimum iOS Version
- Target: iOS 12.0+ (already configured)
- Muse SDK 8.0.0 compatibility verified

## Success Criteria

### Functional Requirements
- [ ] Device discovery works reliably
- [ ] Connection/disconnection cycle is stable
- [ ] All signal types stream correctly (EEG, PPG, fNIRS)
- [ ] Quality metrics and artifacts are available
- [ ] Error handling is comprehensive
- [ ] App works in background (if required)

### Performance Requirements
- [ ] Connection time < 10 seconds
- [ ] Data latency < 100ms
- [ ] Memory usage remains stable
- [ ] Battery impact is minimal
- [ ] No memory leaks during long sessions

### Quality Requirements
- [ ] All existing Dart tests pass
- [ ] New iOS-specific tests added
- [ ] Code follows Swift style guidelines
- [ ] Documentation is complete
- [ ] Error messages are user-friendly

## Conclusion

This implementation plan provides a comprehensive roadmap for integrating the Muse iOS SDK with our Flutter application. The modular approach ensures maintainability, while the phased rollout minimizes risk and allows for iterative improvement. The focus on thread safety, error handling, and lifecycle management will result in a robust and reliable iOS implementation that matches the quality of our existing Android implementation.

The plan aligns with our existing Dart platform channel structure and maintains consistency across platforms, ensuring a seamless user experience regardless of the target platform.
