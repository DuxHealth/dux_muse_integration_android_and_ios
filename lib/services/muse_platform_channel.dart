/// This module defines the [MusePlatformChannel] class, which provides a platform-specific interface for interacting with Muse EEG devices.
/// It uses Flutter's platform channels to communicate with native code, allowing for device discovery, connection, data streaming, and error handling.
/// The class includes methods for initializing the SDK, scanning for devices, connecting/disconnecting devices, starting/stopping data streams, and handling real-time events.
/// ### MusePlatformChannel Subcomponents
///
/// - **Channel Names**
///   - `muse_methods`: Method channel for commands (e.g., initializeSDK, scanDevices, connectDevice, etc.)
///   - `muse_events`: Event channel for real-time events (e.g., device discovery, connection status, EEG data, errors)

import 'package:flutter/services.dart';
import '../models/muse_device.dart';
import '../models/muse_data.dart';
import '../models/muse_status.dart';

class MusePlatformChannel {
  // Channel names - must match native side
  static const MethodChannel _methodChannel = MethodChannel('muse_methods');
  static const EventChannel _eventChannel = EventChannel('muse_events');

  // Singleton pattern for easy access
  static final MusePlatformChannel _instance = MusePlatformChannel._internal();
  factory MusePlatformChannel() => _instance;
  MusePlatformChannel._internal();

  // MethodChannel methods for commands
  Future<bool> initializeSDK() async {
    try {
      final bool result = await _methodChannel.invokeMethod('initializeSDK');
      return result;
    } on PlatformException catch (e) {
      print('Error initializing SDK: ${e.message}');
      return false;
    }
  }

  Future<List<MuseDevice>> scanDevices() async {
    try {
      final List<dynamic> result = await _methodChannel.invokeMethod('scanDevices');
      return result.map((device) => MuseDevice.fromMap(device)).toList();
    } on PlatformException catch (e) {
      print('Error scanning devices: ${e.message}');
      return [];
    }
  }

  Future<bool> stopScan() async {
    try {
      final bool result = await _methodChannel.invokeMethod('stopScan');
      return result;
    } on PlatformException catch (e) {
      print('Error stopping scan: ${e.message}');
      return false;
    }
  }

  Future<bool> connectDevice(String deviceId) async {
    try {
      final bool result = await _methodChannel.invokeMethod('connectDevice', {'deviceId': deviceId});
      return result;
    } on PlatformException catch (e) {
      print('Error connecting to device: ${e.message}');
      return false;
    }
  }

  Future<bool> disconnectDevice() async {
    try {
      final bool result = await _methodChannel.invokeMethod('disconnectDevice');
      return result;
    } on PlatformException catch (e) {
      print('Error disconnecting device: ${e.message}');
      return false;
    }
  }

  Future<bool> startDataStream() async {
    try {
      final bool result = await _methodChannel.invokeMethod('startDataStream');
      return result;
    } on PlatformException catch (e) {
      print('Error starting data stream: ${e.message}');
      return false;
    }
  }

  Future<bool> stopDataStream() async {
    try {
      final bool result = await _methodChannel.invokeMethod('stopDataStream');
      return result;
    } on PlatformException catch (e) {
      print('Error stopping data stream: ${e.message}');
      return false;
    }
  }

  // EventChannel streams for real-time data
  Stream<MuseDevice> get deviceDiscoveryStream {
    return _eventChannel
        .receiveBroadcastStream('deviceDiscovery')
        .map((event) => MuseDevice.fromMap(event));
  }

  Stream<MuseStatus> get connectionStatusStream {
    return _eventChannel
        .receiveBroadcastStream('connectionStatus')
        .map((event) => MuseStatus.fromMap(event));
  }

  Stream<MuseData> get eegDataStream {
    return _eventChannel
        .receiveBroadcastStream('eegData')
        .map((event) => MuseData.fromMap(event));
  }

  Stream<String> get errorEventsStream {
    return _eventChannel
        .receiveBroadcastStream('errorEvents')
        .map((event) => event.toString());
  }
}