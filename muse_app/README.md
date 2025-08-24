# muse_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

# Development Journal

## Phase 1: Project Foundation (Day 1)
**Target**: Working Flutter project with native SDK integration

### Implementation Summary
Successfully completed all Phase 1 requirements, establishing a solid foundation for the Muse EEG headband mobile app with both Android and iOS SDK integration.

### What Was Accomplished

#### 1. Flutter Project Setup
- Created new Flutter project using `flutter create muse_app`
- Project structure properly initialized with all platform directories
- Git repository already existed, no additional configuration needed

#### 2. Android SDK Integration
- **Muse SDK JAR**: Copied `libmuse_android.jar` to `android/app/libs/`
- **Native Libraries**: Copied `.so` files to `android/app/src/main/jniLibs/[arch]/` for all architectures:
  - `arm64-v8a/` (ARM64)
  - `armeabi-v7a/` (ARM32)
  - `x86/` (Intel 32-bit)
  - `x86_64/` (Intel 64-bit)
- **Build Configuration**: Updated `android/app/build.gradle.kts` to include JAR dependencies using `implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.jar"))))`
- **Permissions**: Added comprehensive Bluetooth and location permissions to `android/app/src/main/AndroidManifest.xml` with detailed documentation explaining why each permission is required

#### 3. iOS SDK Integration
- **Framework**: Copied `Muse.framework` to `ios/` directory
- **Permissions**: Added iOS Bluetooth and location permissions to `ios/Runner/Info.plist`:
  - `NSBluetoothAlwaysUsageDescription`
  - `NSBluetoothPeripheralUsageDescription`
  - `NSLocationWhenInUseUsageDescription`
- **Project Configuration**: Documented Xcode integration steps for later implementation

### What Was Skipped and Why

#### iOS Project Configuration (Xcode Integration)
- **Skipped**: Manual editing of `ios/Runner.xcodeproj/project.pbxproj`
- **Reason**: High risk of breaking the iOS project due to complex file structure and UUID dependencies
- **Alternative**: Comprehensive documentation of Xcode steps for when macOS access is available
- **Impact**: iOS framework is ready and permissions are configured, only Xcode integration remains

#### iOS Build Testing
- **Skipped**: Building and testing iOS version
- **Reason**: Requires macOS environment and Xcode
- **Alternative**: Android build testing confirms integration approach is correct
- **Impact**: No verification of iOS integration until macOS access

### Technical Decisions Made

#### 1. Kotlin DSL vs Groovy
- **Decision**: Used existing `build.gradle.kts` (Kotlin DSL) instead of converting to Groovy
- **Reason**: More modern, type-safe, and better IDE support
- **Result**: Cleaner dependency configuration with `fileTree(mapOf("dir" to "libs", "include" to listOf("*.jar")))`

#### 2. Comprehensive Permission Documentation
- **Decision**: Added detailed comments explaining why each permission is required
- **Reason**: Future maintenance, security audits, and compliance requirements
- **Result**: Self-documenting code that explains the Muse SDK integration requirements

#### 3. Safe iOS Approach
- **Decision**: Document Xcode steps rather than manually edit project files
- **Reason**: Prevent project corruption and ensure reliable iOS integration
- **Result**: Framework ready, permissions configured, clear path forward

### Build Verification
- **Android Build**: Successfully tested with `flutter build apk --debug`
- **Integration Status**: All Muse SDK components properly linked and accessible
- **Permission Status**: Bluetooth and location permissions properly declared for both platforms

### Next Phase Preparation
Phase 1 foundation is complete and stable. Ready to proceed with Phase 2: Platform Channels implementation, which will establish Flutter ↔ Native SDK communication.

## Phase 2: Platform Channels (Day 2)
**Target**: Flutter can communicate with native Muse SDK

### Implementation Summary
Successfully implemented the Flutter side of platform channels, establishing the communication interface between Flutter UI and native Muse SDK code. Created comprehensive data models and platform channel service architecture.

### What Was Accomplished

#### 1. Data Model Architecture
- **MuseDevice Model**: Complete device representation with ID, name, address, connection status, signal strength, and optional metadata
- **MuseData Model**: EEG data structure supporting 4-channel data, accelerometer data, battery level, and artifact detection
- **MuseStatus Model**: Connection state management with device information and error handling
- **Comprehensive Documentation**: Added detailed docstrings explaining each model's purpose and usage

#### 2. Platform Channel Service Implementation
- **MethodChannel Setup**: Established `muse_methods` channel for command-based communication
- **EventChannel Setup**: Established `muse_events` channel for real-time data streaming
- **Command Methods**: Implemented all Muse SDK commands:
  - `initializeSDK()` - SDK initialization
  - `scanDevices()` - Bluetooth device discovery
  - `stopScan()` - Stop device scanning
  - `connectDevice(deviceId)` - Connect to specific device
  - `disconnectDevice()` - Disconnect from device
  - `startDataStream()` - Begin EEG data streaming
  - `stopDataStream()` - Stop data streaming

#### 3. Event Streaming Architecture
- **Device Discovery Stream**: Real-time updates for new devices found during scanning
- **Connection Status Stream**: Live connection state changes and device information
- **EEG Data Stream**: Continuous 256 Hz EEG sensor data streaming
- **Error Events Stream**: Real-time error notifications and status updates

#### 4. Flutter UI Implementation
- **Basic App Structure**: Material Design app with proper theming
- **Platform Channel Integration**: UI connected to platform channel service
- **Event Listeners**: Real-time UI updates based on platform channel events
- **User Interface**: Initialize SDK and Scan Devices buttons with status display
- **Device List**: Dynamic list showing discovered Muse devices with connection status

### Technical Architecture

#### Platform Channel Design
