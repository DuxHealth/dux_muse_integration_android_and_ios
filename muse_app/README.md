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

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 📞 Support

For questions, issues, or contributions:

[Dan Riesel](mailto:dan.r.dan@gmail.com)

---


