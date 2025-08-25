/// Provides a platform-specific interface for interacting with Muse EEG devices.
/// Uses Flutter's platform channels to communicate with native code for device discovery, connection, data streaming, and error handling.
/// Implements MethodChannel for commands and EventChannel for real-time data streaming.
library;
import 'package:flutter/services.dart';
import '../models/muse_device.dart';
import '../models/muse_data.dart';
import '../models/muse_status.dart';
import '../services/logging_service.dart';

class MusePlatformChannel {
  // Channel names - must match native side
  static const MethodChannel _methodChannel = MethodChannel('muse_methods');
  static const EventChannel _eventChannel = EventChannel('muse_events');
  
  // Logging service
  static final LoggingService _log = LoggingService();

  // Singleton pattern for easy access
  static final MusePlatformChannel _instance = MusePlatformChannel._internal();
  factory MusePlatformChannel() => _instance;
  MusePlatformChannel._internal();

  // MethodChannel methods for commands
  Future<bool> initializeSDK() async {
    _log.platformCall('initializeSDK');
    try {
      final dynamic result = await _methodChannel.invokeMethod('initializeSDK');
      
      // Handle the case where native side returns a map for permission status
      if (result is Map) {
        final status = result['status'] as String?;
        if (status == 'permissions_required') {
          // Return false to indicate initialization is pending permissions
          return false;
        }
      }
      
      // Handle boolean result
      if (result is bool) {
        _log.platformResponse('initializeSDK', result);
        return result;
      }
      
      // Default to false if result type is unexpected
      _log.platformResponse('initializeSDK', 'unexpected_result_type', false);
      return false;
    } on PlatformException catch (e) {
      _log.platformResponse('initializeSDK', e.message, false);
      return false;
    }
  }

  Future<List<MuseDevice>> scanDevices() async {
    try {
      final List<dynamic> result = await _methodChannel.invokeMethod('scanDevices');
      return result.map((device) => MuseDevice.fromMap(device)).toList();
    } on PlatformException catch (e) {
      _log.error('Error scanning devices: ${e.message}');
      return [];
    }
  }

  Future<bool> stopScan() async {
    try {
      final bool result = await _methodChannel.invokeMethod('stopScan');
      return result;
    } on PlatformException catch (e) {
      _log.error('Error stopping scan: ${e.message}');
      return false;
    }
  }

  Future<bool> connectDevice(String deviceId) async {
    try {
      final bool result = await _methodChannel.invokeMethod('connectDevice', {'deviceId': deviceId});
      return result;
    } on PlatformException catch (e) {
      _log.error('Error connecting to device: ${e.message}');
      return false;
    }
  }

  Future<bool> disconnectDevice([String? deviceId]) async {
    try {
      final bool result = await _methodChannel.invokeMethod('disconnectDevice', 
        deviceId != null ? {'deviceId': deviceId} : null);
      return result;
    } on PlatformException catch (e) {
      _log.error('Error disconnecting device: ${e.message}');
      return false;
    }
  }

  Future<bool> startDataStream() async {
    try {
      final bool result = await _methodChannel.invokeMethod('startDataStream');
      return result;
    } on PlatformException catch (e) {
      _log.error('Error starting data stream: ${e.message}');
      return false;
    }
  }

  Future<bool> stopDataStream() async {
    try {
      final bool result = await _methodChannel.invokeMethod('stopDataStream');
      return result;
    } on PlatformException catch (e) {
      _log.error('Error stopping data stream: ${e.message}');
      return false;
    }
  }

  Future<bool> startDeviceScan() async {
    try {
      final bool result = await _methodChannel.invokeMethod('startDeviceScan');
      return result;
    } on PlatformException catch (e) {
      _log.error('Error starting device scan: ${e.message}');
      return false;
    }
  }

  Future<bool> stopDeviceScan() async {
    try {
      final bool result = await _methodChannel.invokeMethod('stopDeviceScan');
      return result;
    } on PlatformException catch (e) {
      _log.error('Error stopping device scan: ${e.message}');
      return false;
    }
  }

  // EventChannel streams for real-time data
  Stream<Map<String, dynamic>> get eventsStream {
    return _eventChannel
        .receiveBroadcastStream()
        .map((event) {
          // Handle the type conversion more carefully
          if (event is Map) {
            // Convert Map<Object?, Object?> to Map<String, dynamic>
            return Map<String, dynamic>.fromEntries(
              event.entries.map((entry) => MapEntry(
                entry.key.toString(),
                entry.value,
              )),
            );
          }
          // If it's not a Map, return an empty map to avoid crashes
          return <String, dynamic>{};
        });
  }

  // These streams now work by filtering the main eventsStream
  Stream<MuseDevice> get deviceDiscoveryStream {
    return eventsStream
        .where((event) => event['type'] == 'deviceDiscovery')
        .map((event) => MuseDevice.fromMap(event['data']['devices'][0]));
  }

  Stream<MuseStatus> get connectionStatusStream {
    return eventsStream
        .where((event) => event['type'] == 'connectionStatus')
        .map((event) => MuseStatus.fromMap(event['data']));
  }

  Stream<MuseData> get eegDataStream {
    return eventsStream
        .where((event) => event['type'] == 'eegData')
        .map((event) => MuseData.fromMap(event['data']));
  }

  Stream<String> get errorEventsStream {
    return eventsStream
        .where((event) => event['type']?.toString().contains('Error') == true)
        .map((event) => event['data']['error'] ?? 'Unknown error');
  }
}
