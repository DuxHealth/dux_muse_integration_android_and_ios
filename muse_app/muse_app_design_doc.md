# Muse EEG Headband Mobile App - Design Document

## Overview and Project Purpose

Build a simple cross-platform Flutter application that connects to Muse EEG headband devices on both Android and iOS. The app will demonstrate:

- **Device Discovery**: Scan and identify nearby Muse devices
- **Connection Management**: Connect/disconnect to selected device
- **Data Reception**: Receive EEG and sensor data from device
- **Data Transmission**: Send commands/configuration to device
- **Error Handling**: Graceful handling of connection issues and device errors
- **Security**: Secure Bluetooth communication
- **Testing**: Comprehensive unit and integration tests

**Success Indicators**: Simple UI showing status for each phase (scanning, connecting, receiving data). **Bonus**: Real-time EEG signal visualization.

## Architecture and Project Design

### **System Architecture**
```
┌─────────────────────────────────────┐
│           Flutter App UI            │
│        (Dart - main.dart)           │
└─────────────┬───────────────────────┘
              │ MethodChannel/EventChannel
    ┌─────────┴─────────┐
    │                   │
┌───▼────────┐    ┌────▼──────┐
│  Android   │    │    iOS    │
│ Native     │    │  Native   │
│(Kotlin)    │    │ (Swift)   │
└───┬────────┘    └────┬──────┘
    │                  │
┌───▼────────┐    ┌────▼──────┐
│libmuse_    │    │ libmuse.  │
│android.jar │    │framework  │
└────────────┘    └───────────┘
```

### **Core Components**

1. **Flutter Layer**
   - UI widgets for device list, connection status, data display
   - Platform channel communication manager
   - State management (Provider/Bloc)

2. **Native Android Layer** 
   - `MuseManagerAndroid` - Device scanning
   - `Muse` - Device connection/control
   - `MuseDataListener` - Data reception
   - `MuseConnectionListener` - Connection state management

3. **Native iOS Layer**
   - `IXNMuseManagerIos` - Device scanning  
   - `IXNMuse` - Device connection/control
   - `IXNMuseDataListener` - Data reception
   - `IXNMuseConnectionListener` - Connection state management

### **Dependencies**
- **Flutter SDK** (latest stable)
- **Muse SDK 8.0.0** (Android & iOS)
- **Platform Channels** for native communication
- **Permission handlers** (Bluetooth, Location)

## Testing Strategy

### **Unit Tests**
- **Flutter**: Widget tests, state management logic
- **Native**: Mock Muse SDK responses, connection state transitions
- **KPI**: 90%+ code coverage

### **Integration Tests** 
- **End-to-end**: Device discovery → connection → data reception flow
- **Platform channels**: Flutter ↔ Native communication
- **KPI**: All critical user flows covered

### **Device Testing**
- **Physical Muse device**: Real connection and data streaming tests
- **Multiple devices**: Android phones, iOS devices (when available)
- **Edge cases**: Bluetooth off, device disconnection, app backgrounding

### **Security Testing**
- Bluetooth pairing validation
- Data transmission encryption verification
- Permission handling compliance

## Implementation Plan

### **Phase 1: Project Foundation** (Day 1)
**Target**: Working Flutter project with native SDK integration

1. **Setup Flutter Project** (1 hour)
   - `flutter create muse_app`
   - Configure Git repository
   - **KPI**: `flutter doctor` shows no issues

2. **Android SDK Integration** (2 hours)
   - Copy `libmuse_android.jar` to `android/app/libs/`
   - Copy `.so` files to `android/app/src/main/jniLibs/[arch]/`
   - Update `android/app/build.gradle`
   - Add Bluetooth permissions to `AndroidManifest.xml`
   - **KPI**: Android build succeeds without errors

3. **iOS SDK Integration** (2 hours)
   - Copy `libmuse.framework` to `ios/`
   - Update `ios/Runner.xcodeproj` settings
   - Add Bluetooth permissions to `Info.plist`
   - **KPI**: iOS build succeeds (on macOS environment)

### **Phase 2: Platform Channels** (Day 2)  
**Target**: Flutter can communicate with native Muse SDK

4. **Create Platform Channels** (3 hours)
   - Implement `MethodChannel` in Flutter for commands
   - Implement `EventChannel` for continuous data streaming
   - Create native method handlers (Android Kotlin, iOS Swift)
   - **KPI**: Flutter can call native methods and receive responses

5. **Basic SDK Initialization** (2 hours)
   - Initialize `MuseManagerAndroid` / `IXNMuseManagerIos`
   - Handle runtime permission requests
   - **KPI**: SDK initializes without crashes

### **Phase 3: Device Discovery** (Day 3)
**Target**: App can find and list Muse devices

6. **Implement Device Scanning** (4 hours)
   - Native: Implement `MuseListener` / `IXNMuseListener`
   - Flutter: Create device list UI
   - Handle scan start/stop from Flutter
   - **KPI**: App displays list of nearby Muse devices

### **Phase 4: Device Connection** (Day 4)
**Target**: App can connect to selected Muse device

7. **Implement Connection Management** (4 hours)
   - Native: Implement `MuseConnectionListener` / `IXNMuseConnectionListener`
   - Flutter: Connection status UI and controls
   - Handle connect/disconnect commands
   - **KPI**: App successfully connects to and disconnects from Muse device

### **Phase 5: Data APIs — EEG, PPG, FNIR & Signal Quality** (Day 5)
**Target**: Dart-first APIs to start/stop acquisition and stream data/quality for EEG, PPG, and FNIR

8. **Implement Signal Acquisition & Streams** (5 hours)
   - Native: Implement `MuseDataListener` / `IXNMuseDataListener` handlers for EEG, PPG, FNIR
   - Platform channels: Define start/stop methods per signal type and corresponding EventChannel streams
   - Flutter package API: Expose `startEeg()`, `stopEeg()`, `eegStream`, `startPpg()`, `stopPpg()`, `ppgStream`, `startFnir()`, `stopFnir()`, `fnirStream`
   - **KPI**: Real-time streams deliver data at expected sampling rates for all three signals

9. **Implement Signal Quality Measurement & Streams** (3 hours)
   - Native: Add quality metrics providers/listeners for EEG, PPG, FNIR
   - Platform channels: Define start/stop quality methods and EventChannel streams per signal
   - Flutter package API: Expose `startEegQuality()`, `stopEegQuality()`, `eegQualityStream` (similarly for PPG/FNIR)
   - **KPI**: Quality streams emit periodic quality metrics that reflect device/sensor conditions

### **Phase 6: Device Information API & Error Handling** (Day 6)
**Target**: Provide comprehensive device info and robust error recovery

10. **Implement Device Information API** (3 hours)
    - Native: Map fields from Muse SDK to a unified device info structure
    - Flutter package API: Expose `getDeviceInfo()` returning name, type/family, state (connected/not), serial number, sampling frequency, gain (if applicable), firmware version, battery level, and channel information
    - **KPI**: `getDeviceInfo()` returns complete, accurate info for Muse 2 and Muse 2 Gen 3

11. **Error Handling & Recovery** (3 hours)
    - Implement `MuseErrorListener` / `IXNMuseErrorListener`
    - Add connection timeouts, retry/backoff, and error surface via Dart exceptions and status streams
    - Handle edge cases (Bluetooth off, permission denied, device disconnection)
    - **KPI**: All critical error scenarios are surfaced clearly and recovered without crashes

### **Phase 7: Packageization & Public Dart API** (Day 7)
**Target**: Flutter package that can be integrated without writing native code

12. **Define Public API Surface** (3 hours)
    - Finalize Dart API for device discovery, connection, device info, signals (EEG/PPG/FNIR), and quality streams
    - Ensure null-safety, clear types, and consistent naming
    - **KPI**: A single import provides all functionality needed by app integrators

13. **Package Structure & Example App** (3 hours)
    - Organize code as a Flutter plugin/package with an example app consuming the package
    - Include platform channel glue internally so integrators write no native code
    - **KPI**: Example app integrates the package solely via Dart, no native edits

14. **Automated Tests** (4 hours)
    - Add unit tests for Dart API and stream behaviors (mocks/fakes for native)
    - Add integration tests for platform channels
    - **KPI**: All tests pass; 90%+ coverage on package Dart code

### **Phase 8: Compatibility & Device Testing** (Day 8)
**Target**: Validated on devices and across phone models

15. **Muse Device Compatibility** (3 hours)
    - Test with Muse 2 and Muse 2 Gen 3 (Athena)
    - Verify device info fields, data/quality streams and connection stability
    - **KPI**: All required capabilities verified on both device models

16. **Android Phone Coverage** (3 hours)
    - Test on at least two different Android smartphones (different vendors/OS versions)
    - **KPI**: Stable operation across phones; no device-specific regressions

### **Phase 9: Documentation & Release Readiness** (Day 9)
**Target**: Well-documented package ready for internal distribution

17. **Documentation** (3 hours)
    - Write package README with setup, permissions, quick-start, API reference, and examples
    - Generate API docs and add usage snippets for signals and quality streams
    - **KPI**: A new app can integrate the package using README alone

18. **Release Prep** (2 hours)
    - Add CHANGELOG, LICENSE, and versioning
    - Validate CI builds and run tests
    - **KPI**: Package build green and tagged for release

### **Bonus: Signal Visualization** (Optional Day 8)
13. **EEG Signal Display** (6 hours)
    - Implement real-time chart widget
    - Display EEG channels as waveforms
    - Add basic signal filtering
    - **KPI**: Live EEG visualization with smooth 60fps updates

## Platform-Specific Considerations

### **Android Specific**
- **Testing**: Can be fully developed and tested using physical Android device
- **Permissions**: Runtime permission requests for Bluetooth and Location
- **Architecture**: ARMv7, ARM64, x86, x86_64 native libraries required

### **iOS Specific** 
- **Development Limitation**: Requires macOS environment for building and testing
- **Permissions**: Bluetooth usage description mandatory in Info.plist
- **App Lifecycle**: Handle app backgrounding (Bluetooth may disconnect)

## Other Important Notes

### **Development Environment**
- **Cursor AI IDE**: Excellent for Flutter development, supports both platforms
- **Android**: Full development/testing capability with physical device
- **iOS**: Code writing in Cursor, but requires macOS access for final build/test

### **Security Considerations**
- Bluetooth LE communication is encrypted by default
- Ensure proper permission handling for both platforms  
- No sensitive data storage required (real-time streaming only)

### **Performance Requirements**
- **EEG Sampling Rate**: 256 Hz (256 samples/second)
- **UI Update Rate**: 30-60 FPS for smooth visualization
- **Memory**: Efficient data buffering to prevent memory leaks

### **Future Extensibility**
- Architecture supports adding more sensor types
- Platform channel design allows easy native feature additions
- Flutter framework enables future web/desktop deployment