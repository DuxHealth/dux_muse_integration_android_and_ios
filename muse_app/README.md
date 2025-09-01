# Dux muse_app

A new Flutter project.

## Task definition:

Create a Flutter package bridging the Muse SDK with the following capabilities:
- Scan for available Muse devices
- Connect to a Muse device
- Get device information: name, type/family, state (connected/not), serial number, sampling frequency, gain (if applicable), firmware version, battery level, channel information.

For each of the measured signals (EEG, PPG and fNIRS) 
- Start signal acquisition
- Stream signals in real time (a stream that can be listened)
- Stop signal acquisition
- Start signal quality measurement
- Stream signal quality data in real time  (a stream that can be listened)
- Stop signal quality measurement

## Supported Signal Types

### Required Signals (per specification)
- **EEG (Electroencephalography)**: Electrical brain activity measurement
  - Channels: 4-8 channels depending on device model and preset
  - Sampling rates: 128-256 Hz depending on preset
- **PPG (Photoplethysmography)**: Pulse and heart rate measurement
  - Sampling rate: 64 Hz
  - Available on specific presets for MU_05 and MS_03 devices
- **fNIRS (functional Near-Infrared Spectroscopy)**: Optical hemodynamics measurement
  - In LibMuse SDK: Referred to as "Optics" 
  - Sampling rate: 64 Hz
  - Optical channels: 4-16 channels depending on preset

### Additional Available Signals (not required but supported)
- **Accelerometer & Gyroscope**: Motion sensors (52 Hz)
- **DRL/REF**: Reference and drive signals (32 Hz)
- **Battery**: Device battery level (0.1-1 Hz)
- **Thermistor**: Skin temperature (16 Hz)
- **Magnetometer, UV, Pressure**: Available on glasses-only presets (not on headbands)

### Device-Preset Mapping
The available signals depend on the device model and selected preset:
- **MU_05 (MuseS-A08C)**: Supports EEG, PPG, and Optics (fNIRS) on specific presets
- **MS_03 (MuseS-C378)**: Supports EEG and Optics (fNIRS) on specific presets
- **MU_02**: Limited preset support, primarily EEG-focused

### Requirements:
- The package can be integrated into a Flutter app without writing native code
- The package was tested to work with Muse 2 and Muse 2 Gen 3 (Athena)
- The package was tested to work on at least two android smartphones
- The package is well documented

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Known Issues

### Infinite "Strange Type: 0" Errors After Disconnection
**Issue**: After disconnecting from a Muse device, you may see infinite log messages like "MU-02 strange type: 0" or "MS-03 strange type: 0".

**Root Cause**: This is a known issue with the Muse SDK's `runAsynchronously()` method. The SDK's internal thread continues processing packets even after disconnection, leading to corrupted or invalid packet types.

**Affected Devices**: 
- MU-02 (Muse 2016)
- MS-03 (MuseS 2025)
- Other Muse device models

**Workaround**: The app automatically stops processing packets for disconnected devices to prevent these errors. The errors will stop when you turn off the device or restart the app.

**Technical Details**: This is related to a race condition in the Muse SDK when `runAsynchronously()` is called on a different thread than the one that delivered the DISCONNECTED notification. The SDK documentation recommends waiting 1 second before reconnecting to avoid this issue.

