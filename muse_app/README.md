# Dux Muse EEG Flutter App

A comprehensive Flutter application that provides a complete bridge to the Muse EEG SDK, enabling seamless integration with Muse EEG devices for real-time brain activity monitoring, signal acquisition, and data streaming.

## 🧠 Overview

This project implements a production-ready Flutter application that bridges the Muse SDK with Flutter's cross-platform capabilities. It provides a clean, reactive API for connecting to Muse EEG devices, acquiring various types of biosignals (EEG, PPG, fNIRS), and managing device presets and signal quality measurements.

### Key Features

- **🔍 Device Discovery**: Scan and identify nearby Muse devices with real-time updates
- **🔗 Connection Management**: Robust connection handling with automatic retry and reconnection
- **📊 Multi-Signal Support**: EEG, PPG (heart rate), and fNIRS (optical hemodynamics) data acquisition
- **⚙️ Preset Management**: Dynamic device configuration with signal capability validation
- **📈 Quality Monitoring**: Real-time signal quality assessment and artifact detection
- **🔄 Reactive Architecture**: Stream-based reactive programming with comprehensive state management
- **🛡️ Error Handling**: Graceful error recovery with user-friendly messages and retry mechanisms
- **📱 Cross-Platform**: Native Android and iOS support through Flutter platform channels

## 🏗️ Architecture

### Design Patterns

The Dart application layer implements several well-established design patterns to ensure clean, maintainable, and extensible code:

#### **1. Facade Pattern**
- **Implementation**: `MuseController` class
- **Purpose**: Provides a simplified interface to the complex Muse SDK operations
- **Benefits**: Hides complexity of platform channels, retry logic, and state management from UI layer
- **Usage**: UI components interact only with `MuseController.createDefault()` instead of direct platform communication

#### **2. Singleton Pattern**
- **Implementation**: `MusePlatformChannel` and `LoggingService` classes
- **Purpose**: Ensures single instance management for platform communication and logging
- **Benefits**: Consistent state across the application, efficient resource usage
- **Usage**: `MusePlatformChannel()` and `LoggingService()` always return the same instance

#### **3. Factory Pattern**
- **Implementation**: `MuseController.createDefault()` factory constructor
- **Purpose**: Creates controller instances with default dependencies
- **Benefits**: Hides dependency injection complexity from UI layer
- **Usage**: `final controller = MuseController.createDefault();`

#### **4. State Machine Pattern**
- **Implementation**: `ConnectionStateMachine` class
- **Purpose**: Manages device connection states with validated transitions
- **Benefits**: Prevents invalid state transitions, provides state history tracking
- **Usage**: Controls device connection lifecycle (disconnected → connecting → connected → failed)

#### **5. Observer Pattern**
- **Implementation**: Stream-based reactive programming throughout the application
- **Purpose**: Enables real-time UI updates based on device state changes
- **Benefits**: Decoupled components, automatic UI updates, reactive programming
- **Usage**: `controller.devices$.listen()`, `controller.signals$.listen()`, etc.

#### **6. Strategy Pattern**
- **Implementation**: `ConnectionErrorHandler` with different recovery strategies
- **Purpose**: Provides different error recovery approaches based on error type
- **Benefits**: Flexible error handling, easy addition of new recovery strategies
- **Usage**: Different recovery strategies for network, device, permission, and timeout errors

#### **7. Command Pattern**
- **Implementation**: Platform channel method calls and signal control operations
- **Purpose**: Encapsulates operations as method calls that can be queued, logged, and retried
- **Benefits**: Consistent operation handling, retry capability, operation logging
- **Usage**: `startEeg()`, `stopEeg()`, `connectDevice()`, etc.

#### **8. Adapter Pattern**
- **Implementation**: `MusePlatformChannel` as bridge between Flutter and native code
- **Purpose**: Adapts native Muse SDK interface to Flutter/Dart interface
- **Benefits**: Clean separation between Flutter and native code, consistent API
- **Usage**: Converts native data formats to Dart models and vice versa

#### **9. Builder Pattern**
- **Implementation**: Model classes with `fromMap()` constructors and fluent APIs
- **Purpose**: Constructs complex objects step by step with validation
- **Benefits**: Flexible object construction, validation during building
- **Usage**: `MuseDevice.fromMap()`, `DeviceInfo.fromMap()`, etc.

#### **10. Template Method Pattern**
- **Implementation**: Base retry logic in `ConnectionRetryManager`
- **Purpose**: Defines algorithm structure while allowing customization of specific steps
- **Benefits**: Consistent retry behavior, customizable retry policies
- **Usage**: Exponential backoff algorithm with configurable parameters

#### **11. Mediator Pattern**
- **Implementation**: `ConnectionStateManager` coordinating between multiple services
- **Purpose**: Reduces coupling between connection-related services
- **Benefits**: Centralized coordination, easier maintenance
- **Usage**: Manages interactions between retry manager, error handler, and state machines

#### **12. Memento Pattern**
- **Implementation**: State persistence in `ConnectionStateManager`
- **Purpose**: Saves and restores connection states for recovery
- **Benefits**: State recovery after app restart, debugging capabilities
- **Usage**: Persists device connection states to SharedPreferences

#### **13. Chain of Responsibility Pattern**
- **Implementation**: Error handling chain in `ConnectionErrorHandler`
- **Purpose**: Passes error handling requests through a chain of handlers
- **Benefits**: Flexible error processing, easy addition of new error handlers
- **Usage**: Error categorization and recovery strategy selection

#### **14. Composite Pattern**
- **Implementation**: Device signal state management with multiple signal types
- **Purpose**: Treats individual signals and signal groups uniformly
- **Benefits**: Consistent signal management, easy addition of new signal types
- **Usage**: Managing EEG, PPG, fNIR signals as composite signal state

#### **15. Proxy Pattern**
- **Implementation**: `MuseController` as proxy to `MusePlatformChannel`
- **Purpose**: Controls access to platform channel and adds additional functionality
- **Benefits**: Access control, logging, validation, state management
- **Usage**: UI layer accesses platform functionality through controller proxy

### Clean Architecture

The application follows a clean architecture pattern with clear separation of concerns:

```
┌─────────────────────────────────────────────────────────────┐
│                    Presentation Layer                       │
│                        (main.dart)                         │
│  • UI Definition & Layout                                   │
│  • User Interactions                                        │
│  • UI State Management                                      │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      │ Controller API Calls
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                   Controller Layer                          │
│                 (MuseController)                            │
│  • Business Logic Orchestration                             │
│  • Error Handling & Recovery                                │
│  • State Management & Reactive Streams                      │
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

## 📁 Repository Structure

```
muse_app/
├── 📱 lib/                          # Dart application code
│   ├── main.dart                    # UI presentation layer
│   ├── controllers/                 # Business logic controllers
│   ├── models/                      # Data models and entities
│   ├── services/                    # Platform services and utilities
│   └── README.md                    # Dart architecture documentation
├── 🤖 android/                      # Android native implementation
│   └── app/src/main/kotlin/         # Kotlin native code
│       └── README.md                # Android architecture documentation
├── 🍎 ios/                          # iOS native implementation
├── 🧪 test/                         # Comprehensive test suite
│   ├── models/                      # Model unit tests
│   ├── services/                    # Service unit tests
│   └── README.md                    # Testing documentation
├── 📚 docs/                         # Documentation and tutorials
│   └── tutorials/                   # Step-by-step guides
├── 📦 packages/                     # Flutter package dependencies
└── 📋 README.md                     # This file
```

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK** (3.0.0 or higher)
- **Android Studio** (for Android development)
- **Xcode** (for iOS development, macOS only)
- **Muse EEG Device** (Muse 2, Muse 2 Gen 3, or MuseS 2025)
- **Android Device** (API level 21+) or **iOS Device** (iOS 12.0+)

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd muse_app
   ```

2. **Install Flutter dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the application**
   ```bash
   # For Android
   flutter run
   
   # For iOS (macOS only)
   flutter run -d ios
   ```

### Quick Start Example

```dart
import 'package:muse_app/controllers/muse_controller.dart';

// Initialize the Muse controller
final controller = MuseController.createDefault();

// Set up reactive listeners
controller.devices$.listen((devices) {
  print('Found ${devices.length} devices');
});

controller.status$.listen((status) {
  print('Status: $status');
});

// Initialize SDK and start scanning
await controller.initialize();
await controller.startScan();

// Connect to a device
await controller.connect('AA:BB:CC:DD:EE:FF');

// Start EEG signal acquisition
await controller.startEeg('AA:BB:CC:DD:EE:FF');
```

## 📊 Supported Signal Types

### Primary Signals

| Signal Type | Description | Channels | Sampling Rate | Device Support |
|-------------|-------------|----------|---------------|----------------|
| **EEG** | Brain electrical activity | 4-8 channels | 128-256 Hz | All Muse devices |
| **PPG** | Heart rate & pulse | 1-3 channels | 64 Hz | MU_05, MS_03 |
| **fNIRS** | Optical hemodynamics | 4-16 channels | 64 Hz | MU_05, MS_03 |

### Additional Signals

| Signal Type | Description | Sampling Rate | Use Case | Supported by this App |
|-------------|-------------|---------------|----------|-----------------------|
| **Battery** | Device power level & health | 0.1-1 Hz | Power management | Yes |
| **Artifacts** | Blink, jaw clench, headband detection | ~1 Hz | EEG signal quality | Yes |
| **Accelerometer** | Motion detection (X, Y, Z axes) | 52 Hz | Movement artifacts, head position | No |
| **Gyroscope** | Rotation detection (X, Y, Z axes) | 52 Hz | Head movement, orientation | No |
| **Magnetometer** | Magnetic field detection (X, Y, Z axes) | 52 Hz | Compass, orientation | No |
| **Pressure** | Atmospheric pressure (raw & averaged) | Variable | Altitude, environmental | No |
| **UltraViolet** | UV index, UVA, UVB measurement | Variable | Environmental monitoring | No |
| **DRL/REF** | Driven Right Leg & Reference electrodes | 128-256 Hz | EEG signal quality | No |
| **Thermistor** | Skin temperature | 16 Hz | Physiological monitoring | No |

If you wish to support an additional signal, see the [New Signal Types Tutorial](docs/tutorials/how_to_support_new_signal_types.md)

### Device Compatibility

| Device Model | EEG | PPG | fNIRS (Optics) | Presets | Notes |
|--------------|-----|-----|----------------|---------|-------|
| **MuseS 2019 (MU_05)** | ✅ | ✅ | ❌ | Limited | EEG + PPG only |
| **Muse 2 Gen 3 (MU_06)** | ✅ | ✅ | ✅ | Full | Complete feature set (not tested as of this writing) |
| **MuseS 2025 (MS_03)** | ✅ | ❌ | ✅ | Limited | EEG + fNIRS only |

## 📚 Documentation

### Tutorials

- **[Connection Tutorial](docs/tutorials/connection_tutorial.md)**: Complete guide to device discovery, connection, and signal acquisition
- **[EEG Signals](docs/tutorials/use_eeg_signals.md)**: Working with brain electrical activity data
- **[PPG Signals](docs/tutorials/use_ppg_signals.md)**: Heart rate and pulse monitoring
- **[fNIRS Signals](docs/tutorials/use_fNIR_signals.md)**: Optical hemodynamics measurement
- **[Device Presets](docs/tutorials/manage_device_presets.md)**: Configuring device signal capabilities
- **[New Signal Types](docs/tutorials/how_to_support_new_signal_types.md)**: Extending the platform

### Architecture Documentation

- **[Dart Layer](lib/README.md)**: Flutter/Dart architecture and API reference
- **[Android Layer](android/app/src/main/kotlin/README.md)**: Kotlin native implementation
- **[Testing](test/README.md)**: Testing strategy and test coverage

## 🧪 Testing

The project includes comprehensive testing at multiple levels:

### Test Coverage

- **Unit Tests**: 36 tests covering models and services
- **Integration Tests**: End-to-end device communication flows
- **Widget Tests**: UI component testing
- **Platform Tests**: Native layer validation

### Running Tests

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test categories
flutter test test/models/     # Model tests
flutter test test/services/   # Service tests
```

## 🔧 Development

### Project Requirements

- **Flutter**: 3.0.0+
- **Dart**: 3.0.0+
- **Android**: API level 21+ (Android 5.0)
- **iOS**: 12.0+
- **Muse SDK**: 8.0.0+

### Code Style

- **Dart**: Follows Dart/Flutter style guide with comprehensive documentation
- **Kotlin**: Follows Android Kotlin style guide
- **Testing**: Comprehensive test coverage with descriptive test names
- **Documentation**: DartDoc-style documentation for all public APIs

### Building

```bash
# Debug build
flutter build apk --debug

# Release build
flutter build apk --release

# iOS build (macOS only)
flutter build ios --release
```

## 🐛 Known Issues

### Infinite "Strange Type: 0" Errors After Disconnection

**Issue**: After disconnecting from a Muse device, you may see infinite log messages like "MU-02 strange type: 0" or "MS-03 strange type: 0".

**Root Cause**: This is a known issue with the Muse SDK's `runAsynchronously()` method. The SDK's internal thread continues processing packets even after disconnection, leading to corrupted or invalid packet types.

**Affected Devices**: 
- MU-02 (Muse 2016)
- MS-03 (MuseS 2025)
- Other Muse device models

**Workaround**: The app automatically stops processing packets for disconnected devices to prevent these errors. The errors will stop when you turn off the device or restart the app.

**Technical Details**: This is related to a race condition in the Muse SDK when `runAsynchronously()` is called on a different thread than the one that delivered the DISCONNECTED notification. The SDK documentation recommends waiting 1 second before reconnecting to avoid this issue.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- Follow the existing code style and architecture patterns
- Add comprehensive tests for new features
- Update documentation for API changes
- Ensure all tests pass before submitting

## 📦 Open Source Software

This project utilizes the following open source software components:

### Flutter/Dart Dependencies
- **Dart SDK**: BSD-3-Clause
- **Flutter SDK**: BSD-3-Clause
- **cupertino_icons (1.0.8)**: MIT
- **logging (1.3.0)**: BSD-3-Clause
- **logger (2.6.1)**: MIT
- **shared_preferences (2.5.3)**: BSD-3-Clause
- **async (2.13.0)**: BSD-3-Clause
- **boolean_selector (2.1.2)**: BSD-3-Clause
- **characters (1.4.0)**: BSD-3-Clause
- **clock (1.1.2)**: BSD-3-Clause
- **collection (1.19.1)**: BSD-3-Clause
- **fake_async (1.3.3)**: BSD-3-Clause
- **ffi (2.1.4)**: BSD-3-Clause
- **file (7.0.1)**: BSD-3-Clause
- **flutter_lints (5.0.0)**: BSD-3-Clause
- **flutter_test**: BSD-3-Clause
- **flutter_web_plugins**: BSD-3-Clause
- **leak_tracker (11.0.1)**: BSD-3-Clause
- **leak_tracker_flutter_testing (3.0.10)**: BSD-3-Clause
- **leak_tracker_testing (3.0.2)**: BSD-3-Clause
- **lints (5.1.1)**: BSD-3-Clause
- **matcher (0.12.17)**: BSD-3-Clause
- **material_color_utilities (0.11.1)**: Apache-2.0
- **meta (1.16.0)**: BSD-3-Clause
- **path (1.9.1)**: BSD-3-Clause
- **path_provider_linux (2.2.1)**: BSD-3-Clause
- **path_provider_platform_interface (2.1.2)**: BSD-3-Clause
- **path_provider_windows (2.3.0)**: BSD-3-Clause
- **platform (3.1.6)**: BSD-3-Clause
- **plugin_platform_interface (2.1.8)**: BSD-3-Clause
- **shared_preferences_android (2.4.11)**: BSD-3-Clause
- **shared_preferences_foundation (2.5.4)**: BSD-3-Clause
- **shared_preferences_linux (2.4.1)**: BSD-3-Clause
- **shared_preferences_platform_interface (2.4.1)**: BSD-3-Clause
- **shared_preferences_web (2.4.3)**: BSD-3-Clause
- **shared_preferences_windows (2.4.1)**: BSD-3-Clause
- **sky_engine**: BSD-3-Clause
- **source_span (1.10.1)**: BSD-3-Clause
- **stack_trace (1.12.1)**: BSD-3-Clause
- **stream_channel (2.1.4)**: BSD-3-Clause
- **string_scanner (1.4.1)**: BSD-3-Clause
- **term_glyph (1.2.2)**: BSD-3-Clause
- **test_api (0.7.6)**: BSD-3-Clause
- **vector_math (2.2.0)**: BSD-3-Clause
- **vm_service (15.0.2)**: BSD-3-Clause
- **web (1.1.1)**: BSD-3-Clause
- **xdg_directories (1.1.0)**: BSD-3-Clause

### Android Dependencies
- **androidx.activity:activity-ktx (1.8.2)**: Apache-2.0
- **androidx.core:core-ktx (1.12.0)**: Apache-2.0
- **junit:junit (4.13.2)**: Eclipse Public License 1.0
- **org.robolectric:robolectric (4.11.1)**: Apache-2.0
- **androidx.test:core (1.5.0)**: Apache-2.0
- **org.jetbrains.kotlin:kotlin-reflect (1.9.10)**: Apache-2.0
- **io.mockk:mockk (1.13.8)**: Apache-2.0
- **androidx.test.ext:junit (1.1.5)**: Apache-2.0

### Native Libraries
- **libmuse_android.jar**: Proprietary (Muse SDK)

### Problematic Open Source Software

The following components are licensed under terms that may impose certain obligations or restrictions:

- **junit:junit (4.13.2)**: Eclipse Public License 1.0

*Note: The Eclipse Public License is a weak copyleft license that requires modifications to EPL-licensed files to be made available under the same license terms.*

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 📞 Support

For questions, issues, or contributions:

[Dan Riesel](mailto:dan.r.dan@gmail.com)

---


