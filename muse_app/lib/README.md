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
  - **MuseStatus**: Connection state management with device information and error handling
  - All models include comprehensive serialization methods (`fromMap`, `toMap`)

### `services/`
- **Purpose**: Business logic, external API integrations, and utility services
- **Contents**: 
  - **MusePlatformChannel**: Complete platform channel service for native Muse SDK communication
  - **MethodChannel**: All Muse SDK commands (initializeSDK, scanDevices, connectDevice, etc.)
  - **EventChannel**: Real-time data streaming (device discovery, connection status, EEG data, errors)
  - Singleton pattern for easy access across the app

## Development Guidelines

- **File Naming**: Use snake_case for file names (e.g., `muse_device.dart`)
- **Class Naming**: Use PascalCase for class names (e.g., `MuseDevice`)
- **Import Organization**: Group imports by: Flutter/Dart core, third-party packages, local files
- **Documentation**: All public classes and methods have comprehensive Sphinx-style docstrings

## Current Implementation Status

### ✅ **Completed (Phase 2, Step 4)**
- **Data Models**: Complete MuseDevice, MuseData, and MuseStatus classes
- **Platform Channel Service**: Full MethodChannel and EventChannel implementation
- **Flutter UI**: Complete app with SDK initialization and device scanning
- **Event Handling**: Real-time event listeners for device discovery and status updates

### 🔄 **Next Steps (Phase 2, Steps 5-6)**
- **Native Android Handler**: Implement MethodChannel handlers in MainActivity.kt
- **Native iOS Handler**: Implement MethodChannel handlers in AppDelegate.swift
- **SDK Integration**: Connect platform channels to actual Muse SDK calls

## Technical Architecture

### Platform Channel Design
- **Channel Names**: `muse_methods` (commands), `muse_events` (data streaming)
- **Communication Pattern**: Flutter ↔ Platform Channels ↔ Native Muse SDK
- **Data Flow**: Commands sent via MethodChannel, real-time data via EventChannel

### Event Streaming
- **Device Discovery**: Real-time updates for new devices found during scanning
- **Connection Status**: Live connection state changes and device information
- **EEG Data**: Continuous 256 Hz EEG sensor data streaming
- **Error Events**: Real-time error notifications and status updates

## Last Updated

- **Date**: Phase 2 Implementation Complete
- **Version**: 2.0.0
- **Status**: Flutter side of platform channels fully implemented, ready for native integration
