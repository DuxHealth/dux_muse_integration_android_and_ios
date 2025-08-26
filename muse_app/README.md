# Dux muse_app

A new Flutter project.

## Task definition:

Create a Flutter package bridging the Muse SDK with the following capabilities:
- Scan for available Muse devices
- Connect to a Muse device
- Get device information: name, type/family, state (connected/not), serial number, sampling frequency, gain (if applicable), firmware version, battery level, channel information.

For each of the measured signals (EEG, PPG and FNIR) 
- Start signal acquisition
- Stream signals in real time (a stream that can be listened)
- Stop signal acquisition
- Start signal quality measurement
- Stream signal quality data in real time  (a stream that can be listened)
- Stop signal quality measurement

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

