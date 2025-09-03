/// Provides a platform-specific interface for interacting with Muse EEG devices.
/// 
/// This service implements the bridge between Flutter and native platform code (Android/iOS)
/// for all Muse SDK operations. It uses Flutter's platform channels to communicate with
/// native implementations, providing a unified interface for device discovery, connection
/// management, signal acquisition, and real-time data streaming.
/// 
/// Key features:
/// - Device discovery and connection management
/// - Signal acquisition control (EEG, PPG, fNIR)
/// - Quality measurement and artifacts detection
/// - Preset configuration and management
/// - Real-time data streaming via EventChannels
/// - Error handling and validation
/// - Auto-reconnection support
library;
import 'package:flutter/services.dart';
import '../models/muse_device.dart';
import '../models/muse_data.dart';
import '../models/muse_status.dart';
import '../models/device_info.dart';
import '../models/muse_error_event.dart';
import '../services/logging_service.dart';
import '../services/connection_retry_manager.dart';
import 'optics_quality.dart';

/// Information about a Muse preset including its signal capabilities.
/// 
/// This class represents a preset configuration for a Muse device, which determines
/// which signals are available for acquisition. Different presets support different
/// combinations of EEG, PPG, optics, and thermistor signals based on the device
/// model and firmware capabilities.
class PresetOption {
  final String name;
  final String description;
  final bool supportsEeg;
  final bool supportsPpg;
  final bool supportsOptics;
  final bool supportsThermistor;

  const PresetOption({
    required this.name,
    required this.description,
    required this.supportsEeg,
    required this.supportsPpg,
    required this.supportsOptics,
    required this.supportsThermistor,
  });

  /// Create PresetOption from a map returned by the native side.
  factory PresetOption.fromMap(Map<String, dynamic> map) {
    return PresetOption(
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      supportsEeg: map['supportsEeg'] as bool? ?? false,
      supportsPpg: map['supportsPpg'] as bool? ?? false,
      supportsOptics: map['supportsOptics'] as bool? ?? false,
      supportsThermistor: map['supportsThermistor'] as bool? ?? false,
    );
  }

  @override
  String toString() {
    return 'PresetOption(name: $name, description: $description, supportsEeg: $supportsEeg, supportsPpg: $supportsPpg, supportsOptics: $supportsOptics, supportsThermistor: $supportsThermistor)';
  }
}

/// Low-level platform channel service for direct Muse EEG device communication.
/// 
/// This singleton class serves as the direct interface between Flutter and native platform
/// code (Android/iOS) for all Muse SDK operations. It provides raw platform channel communication
/// without state management or business logic.
/// 
/// ## Key Differences from MuseController:
/// 
/// **MusePlatformChannel (Low-Level)**:
/// - Direct platform channel communication
/// - Raw data streams from native side
/// - Technical error messages
/// - Stateless operations
/// - Used internally by MuseController
/// 
/// **MuseController (High-Level)**:
/// - Stateful application management
/// - UI-ready reactive streams
/// - User-friendly error messages with recovery suggestions
/// - Business logic and validation
/// - Auto-reconnection and retry management
/// - Device signal state tracking
/// 
/// ## Usage Recommendation:
/// 
/// Use MuseController for UI components and application features. Only use MusePlatformChannel
/// directly when building lower-level services or implementing custom business logic.
/// 
/// ## Key Responsibilities:
/// 
/// **Device Management:**
/// - SDK initialization and permission handling
/// - Device discovery and scanning
/// - Connection establishment and teardown
/// - Device information retrieval
/// 
/// **Signal Control:**
/// - EEG, PPG, and fNIR signal acquisition start/stop
/// - Quality measurement controls (electrode contact, signal quality)
/// - Artifacts detection (blink, jaw clench, headband fit)
/// - EEG-derived data controls (band powers, HSI precision)
/// 
/// **Configuration:**
/// - Preset management and device configuration
/// - Device ID validation and error handling
/// - Auto-reconnection with configurable retry policies
/// 
/// **Data Streaming:**
/// - Real-time data streams for all signal types
/// - Per-device filtered streams
/// - Quality assessment streams
/// - Error event streams with standardized error handling
/// 
/// **Advanced Features:**
/// - Derived optics quality metrics based on signal analysis
/// - Connection health monitoring
/// - Comprehensive logging and error reporting
/// 
/// ## Usage Pattern:
/// 
/// ```dart
/// final muse = MusePlatformChannel();
/// 
/// // Initialize and discover devices
/// await muse.initializeSDK();
/// final devices = await muse.scanDevices();
/// 
/// // Connect and start data streams
/// await muse.connectDevice(deviceId);
/// await muse.startEeg(deviceId);
/// 
/// // Listen to real-time data
/// muse.eegStream.listen((data) => processEegData(data));
/// muse.eegQualityStream.listen((quality) => updateQualityUI(quality));
/// ```
/// 
/// ## Stream Architecture:
/// 
/// The class provides a unified event stream (`eventsStream`) that filters into specialized
/// streams for different data types. All streams are broadcast streams that can be safely
/// listened to by multiple subscribers without creating additional native subscriptions.
/// 
/// ## Error Handling:
/// 
/// All platform method calls include comprehensive error handling with logging. Device ID
/// validation is performed on the Flutter side before making native calls. Error events
/// are standardized into `MuseErrorEvent` objects for consistent error handling across
/// the application.
/// 
/// ## Thread Safety:
/// 
/// This class is implemented as a singleton and is designed to be thread-safe for typical
/// Flutter usage patterns. All platform channel operations are asynchronous and return
/// Futures that can be safely awaited from any isolate.
class MusePlatformChannel {
  // Channel names - must match native side
  static const MethodChannel _methodChannel = MethodChannel('muse_methods');
  static const EventChannel _eventChannel = EventChannel('muse_events');
  
  // Logging service
  static final LoggingService _log = LoggingService();

  // Connection retry manager for auto-reconnect
  final ConnectionRetryManager _retryManager = ConnectionRetryManager();
  // Expose attempts stream for UI
  Stream<ConnectionRetryAttempt> get retryAttemptsStream => _retryManager.attemptsStream;

  // Derived optics quality service for fNIRS quality metrics
  final OpticsQualityService _opticsQualityService = OpticsQualityService();

  // Singleton pattern for easy access
  static final MusePlatformChannel _instance = MusePlatformChannel._internal();
  factory MusePlatformChannel() => _instance;
  MusePlatformChannel._internal() {
    // Create a single shared broadcast stream so multiple listeners don't
    // repeatedly subscribe/unsubscribe the native EventChannel.
    _sharedEvents = _eventChannel
        .receiveBroadcastStream()
        .map((event) {
          if (event is Map) {
            final safe = Map<String, dynamic>.fromEntries(
              event.entries.map((entry) => MapEntry(
                entry.key.toString(),
                entry.value,
              )),
            );
            final data = safe['data'];
            if (data is Map) {
              safe['data'] = Map<String, dynamic>.fromEntries(
                data.entries.map((entry) => MapEntry(
                  entry.key.toString(),
                  entry.value,
                )),
              );
            }
            return safe;
          }
          return <String, dynamic>{};
        })
        .asBroadcastStream();
    
    // Wire retry manager to platform streams
    _retryManager.attachStreams(
      errorStream: errorStream,
      connectionStatusStream: connectionStatusStream,
      reconnect: connectDevice,
    );
  }

  // Shared broadcast stream of events from native side
  late final Stream<Map<String, dynamic>> _sharedEvents;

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

  Future<bool> startDataStream([String? deviceId]) async {
    try {
      final Map<String, dynamic> arguments = deviceId != null 
          ? {'deviceId': deviceId} 
          : <String, dynamic>{};
      
      final bool result = await _methodChannel.invokeMethod('startDataStream', arguments);
      return result;
    } on PlatformException catch (e) {
      _log.error('Error starting data stream${deviceId != null ? ' for device $deviceId' : ''}: ${e.message}');
      return false;
    }
  }

  Future<bool> stopDataStream([String? deviceId]) async {
    try {
      final Map<String, dynamic> arguments = deviceId != null 
          ? {'deviceId': deviceId} 
          : <String, dynamic>{};
      
      final bool result = await _methodChannel.invokeMethod('stopDataStream', arguments);
      return result;
    } on PlatformException catch (e) {
      _log.error('Error stopping data stream${deviceId != null ? ' for device $deviceId' : ''}: ${e.message}');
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

  // --- Per-signal controls (EEG / PPG / FNIR) ---
  Future<bool> startEeg([String? deviceId]) => _invokeSignalControl('startEeg', deviceId);
  Future<bool> stopEeg([String? deviceId]) => _invokeSignalControl('stopEeg', deviceId);
  Future<bool> startPpg([String? deviceId]) => _invokeSignalControl('startPpg', deviceId);
  Future<bool> stopPpg([String? deviceId]) => _invokeSignalControl('stopPpg', deviceId);
  Future<bool> startFnir([String? deviceId]) => _invokeSignalControl('startFnir', deviceId);
  Future<bool> stopFnir([String? deviceId]) => _invokeSignalControl('stopFnir', deviceId);

  // --- Quality measurement controls ---
  /// Start EEG quality measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> startEegQuality([String? deviceId]) => _invokeSignalControl('startEegQuality', deviceId);
  
  /// Stop EEG quality measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> stopEegQuality([String? deviceId]) => _invokeSignalControl('stopEegQuality', deviceId);
  
  /// Start PPG quality measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> startPpgQuality([String? deviceId]) => _invokeSignalControl('startPpgQuality', deviceId);
  
  /// Stop PPG quality measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> stopPpgQuality([String? deviceId]) => _invokeSignalControl('stopPpgQuality', deviceId);
  
  /// Start fNIRS quality measurement for specified device.
  /// Note: Currently backed by artifacts detection (headband fit, blink, jaw clench).
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> startFnirQuality([String? deviceId]) => _invokeSignalControl('startFnirQuality', deviceId);
  
  /// Stop fNIRS quality measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> stopFnirQuality([String? deviceId]) => _invokeSignalControl('stopFnirQuality', deviceId);
  
  /// Start artifacts detection for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> startArtifacts([String? deviceId]) => _invokeSignalControl('startArtifacts', deviceId);
  
  /// Stop artifacts detection for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> stopArtifacts([String? deviceId]) => _invokeSignalControl('stopArtifacts', deviceId);

  // --- New EEG-Derived Data Controls ---
  /// Start HSI precision measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> startHsiPrecision([String? deviceId]) => _invokeSignalControl('startHsiPrecision', deviceId);
  
  /// Stop HSI precision measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> stopHsiPrecision([String? deviceId]) => _invokeSignalControl('stopHsiPrecision', deviceId);
  
  /// Start band powers measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> startBandPowers([String? deviceId]) => _invokeSignalControl('startBandPowers', deviceId);
  
  /// Stop band powers measurement for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> stopBandPowers([String? deviceId]) => _invokeSignalControl('stopBandPowers', deviceId);
  
  /// Start other EEG-derived measurements for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> startEegDerived([String? deviceId]) => _invokeSignalControl('startEegDerived', deviceId);
  
  /// Stop other EEG-derived measurements for specified device.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> stopEegDerived([String? deviceId]) => _invokeSignalControl('stopEegDerived', deviceId);

  // --- Derived optics quality controls ---
  /// Enable derived fNIRS quality metrics based on OPTICS signal analysis.
  /// This is an optional enhancement that provides quality scores based on signal characteristics.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> enableDerivedOpticsQuality([String? deviceId]) async {
    if (deviceId != null) {
      // Enable for specific device
      _opticsQualityService.enableDerivedQuality = true;
      _setupOpticsQualityProcessing(); // ensure feed is attached
      return true;
    } else {
      // Enable for all devices
      _opticsQualityService.enableDerivedQuality = true;
      _setupOpticsQualityProcessing(); // ensure feed is attached
      return true;
    }
  }

  /// Disable derived fNIRS quality metrics.
  /// @param deviceId Optional device ID. If null, applies to all connected devices.
  /// @return true if successful, false otherwise
  Future<bool> disableDerivedOpticsQuality([String? deviceId]) async {
    if (deviceId != null) {
      // Clear data for specific device
      _opticsQualityService.clearDeviceData(deviceId);
      return true;
    } else {
      // Disable completely
      _opticsQualityService.enableDerivedQuality = false;
      return true;
    }
  }

  // --- Preset management ---
  /// Get supported presets for a device based on its model.
  /// @param deviceId The device ID to get presets for
  /// @return List of PresetOption objects or empty list if error occurred
  Future<List<PresetOption>> getSupportedPresets(String deviceId) async {
    try {
      final List<dynamic> result = await _methodChannel.invokeMethod('getSupportedPresets', {'deviceId': deviceId});
      
      if (result is List) {
        return result.map((item) {
          if (item is Map) {
            return PresetOption.fromMap(Map<String, dynamic>.from(item));
          }
          return null;
        }).whereType<PresetOption>().toList();
      }
      
      _log.error('getSupportedPresets returned unexpected type: ${result.runtimeType}');
      return [];
    } on PlatformException catch (e) {
      _log.error('Error getting supported presets for device $deviceId: ${e.message}');
      return [];
    }
  }

  /// Get current preset for a device.
  /// @param deviceId The device ID to get current preset for
  /// @return Current preset name or null if error occurred
  Future<String?> getCurrentPreset(String deviceId) async {
    try {
      final dynamic result = await _methodChannel.invokeMethod('getCurrentPreset', {'deviceId': deviceId});
      
      if (result is String) {
        return result;
      }
      
      _log.error('getCurrentPreset returned unexpected type: ${result.runtimeType}');
      return null;
    } on PlatformException catch (e) {
      _log.error('Error getting current preset for device $deviceId: ${e.message}');
      return null;
    }
  }

  /// Set preset for a device.
  /// @param deviceId The device ID to set preset for
  /// @param presetName The name of the preset to set
  /// @return true if successful, false otherwise
  Future<bool> setPreset(String deviceId, String presetName) async {
    try {
      final bool result = await _methodChannel.invokeMethod('setPreset', {
        'deviceId': deviceId,
        'presetName': presetName,
      });
      return result;
    } on PlatformException catch (e) {
      _log.error('Error setting preset $presetName for device $deviceId: ${e.message}');
      return false;
    }
  }

  Future<bool> _invokeSignalControl(String method, [String? deviceId]) async {
    try {
      final Map<String, dynamic>? arguments = deviceId != null ? {'deviceId': deviceId} : null;
      final bool result = await _methodChannel.invokeMethod(method, arguments);
      return result;
    } on PlatformException catch (e) {
      _log.error('Error invoking $method${deviceId != null ? ' for device $deviceId' : ''}: ${e.message}');
      return false;
    }
  }

  /// Validates device ID format and returns appropriate error message
  /// @param deviceId The device ID to validate
  /// @return null if valid, error message if invalid
  String? validateDeviceId(String? deviceId) {
    if (deviceId == null || deviceId.isEmpty) {
      return 'Device ID cannot be null or empty';
    }
    
    // Basic MAC address format validation (XX:XX:XX:XX:XX:XX)
    final macAddressRegex = RegExp(r'^([0-9A-Fa-f]{2}[:-]){5}([0-9A-Fa-f]{2})$');
    if (!macAddressRegex.hasMatch(deviceId)) {
      return 'Device ID must be a valid MAC address format (XX:XX:XX:XX:XX:XX)';
    }
    
    return null;
  }

  /// Enhanced connectDevice with validation
  Future<bool> connectDevice(String deviceId) async {
    // Validate device ID on Flutter side
    final validationError = validateDeviceId(deviceId);
    if (validationError != null) {
      _log.error('Device ID validation failed: $validationError');
      return false;
    }
    
    try {
      final bool result = await _methodChannel.invokeMethod('connectDevice', {'deviceId': deviceId});
      return result;
    } on PlatformException catch (e) {
      _log.error('Error connecting to device $deviceId: ${e.message}');
      return false;
    }
  }

  /// Enhanced disconnectDevice with validation
  Future<bool> disconnectDevice([String? deviceId]) async {
    // Validate device ID if provided
    if (deviceId != null) {
      final validationError = validateDeviceId(deviceId);
      if (validationError != null) {
        _log.error('Device ID validation failed: $validationError');
        return false;
      }
    }
    
    try {
      final bool result = await _methodChannel.invokeMethod('disconnectDevice', 
        deviceId != null ? {'deviceId': deviceId} : null);
      return result;
    } on PlatformException catch (e) {
      _log.error('Error disconnecting device${deviceId != null ? ' $deviceId' : ''}: ${e.message}');
      return false;
    }
  }

  /// Retrieves comprehensive information about a specific device.
  /// @param deviceId Optional device ID. If null, returns info for the first connected device.
  /// @return DeviceInfo instance or null if device not found or error occurred
  Future<DeviceInfo?> getDeviceInfo([String? deviceId]) async {
    try {
      final Map<String, dynamic>? arguments = deviceId != null ? {'deviceId': deviceId} : null;
      final dynamic result = await _methodChannel.invokeMethod('getDeviceInfo', arguments);
      
      if (result == null) return null;
      
      if (result is Map) {
        // Convert Map<Object?, Object?> to Map<String, dynamic>
        final Map<String, dynamic> deviceMap = Map<String, dynamic>.from(result);
        return DeviceInfo.fromMap(deviceMap);
      }
      
      _log.error('getDeviceInfo returned unexpected type: ${result.runtimeType}');
      return null;
    } on PlatformException catch (e) {
      _log.error('Error getting device info${deviceId != null ? ' for device $deviceId' : ''}: ${e.message}');
      return null;
    }
  }

  /// Retrieves comprehensive information about all known devices.
  /// @return List of DeviceInfo instances for all devices
  Future<List<DeviceInfo>> getAllDeviceInfo() async {
    try {
      final dynamic result = await _methodChannel.invokeMethod('getAllDeviceInfo');
      
      if (result == null) return [];
      
      if (result is List) {
        return result
            .whereType<Map>()
            .map((map) {
              // Convert Map<Object?, Object?> to Map<String, dynamic>
              final Map<String, dynamic> deviceMap = Map<String, dynamic>.from(map);
              return DeviceInfo.fromMap(deviceMap);
            })
            .whereType<DeviceInfo>()
            .toList();
      }
      
      _log.error('getAllDeviceInfo returned unexpected type: ${result.runtimeType}');
      return [];
    } on PlatformException catch (e) {
      _log.error('Error getting all device info: ${e.message}');
      return [];
    }
  }

  // EventChannel streams for real-time data
  Stream<Map<String, dynamic>> get eventsStream => _sharedEvents;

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
        .map((event) {
          final data = event['data'];
          final safeData = data is Map<String, dynamic>
              ? data
              : Map<String, dynamic>.fromEntries(
                  (data as Map).entries.map((e) => MapEntry(
                        e.key.toString(),
                        e.value,
                      )),
                );
          return (safeData['message'] as String?) ?? (safeData['error'] as String?) ?? 'Error occurred while connecting to the device';
        });
  }

  /// Stream of typed error events from the platform
  /// Maps any event with type ending in 'Error' to MuseErrorEvent using the standardized payload shape
  Stream<MuseErrorEvent> get errorStream {
    return eventsStream
        .where((event) => event['type']?.toString().contains('Error') == true)
        .map((event) {
          final data = event['data'];
          final safeData = data is Map<String, dynamic>
              ? data
              : Map<String, dynamic>.fromEntries(
                  (data as Map).entries.map((e) => MapEntry(
                        e.key.toString(),
                        e.value,
                      )),
                );
          return MuseErrorEvent.fromMap(safeData);
        })
        .where((event) => event != null)
        .cast<MuseErrorEvent>();
  }

  // --- DataPacket-based streams (EEG / PPG / FNIR) ---
  Stream<Map<String, dynamic>> get _dataPacketEvents {
    return eventsStream
        .where((event) => event['type'] == 'dataPacket')
        .map((event) {
          final data = event['data'];
          return data is Map<String, dynamic>
              ? data
              : Map<String, dynamic>.from(data as Map);
        });
  }

  Stream<Map<String, dynamic>> _signalEventsOf(String packetType) {
    return _dataPacketEvents.where((data) => data['type'] == packetType);
  }

  /// Emits raw data packet maps for EEG packets. Shape:
  /// { deviceId, type: 'EEG', payload: { timestamp, channels: {...} }, timestamp }
  Stream<Map<String, dynamic>> get eegStream => _signalEventsOf('EEG');

  /// Emits raw data packet maps for PPG packets. Shape:
  /// { deviceId, type: 'PPG', payload: { timestamp, channels: {...} }, timestamp }
  Stream<Map<String, dynamic>> get ppgStream => _signalEventsOf('PPG');

  /// Emits raw data packet maps for FNIR/Optics packets. Shape:
  /// { deviceId, type: 'OPTICS', payload: { timestamp, channels: {...} }, timestamp }
  Stream<Map<String, dynamic>> get fnirStream => _signalEventsOf('OPTICS');

  /// Internal method to feed OPTICS data to derived quality service
  /// This is called when the fnirStream is actually subscribed to
  void _setupOpticsQualityProcessing() {
    _signalEventsOf('OPTICS').listen((opticsData) {
      _opticsQualityService.processOpticsData(opticsData);
    });
  }

  // --- Quality measurement streams ---
  /// Emits EEG quality data packets. Shape:
  /// { deviceId, type: 'IS_GOOD', payload: { timestamp, channels: { EEG1: bool, EEG2: bool, EEG3: bool, EEG4: bool } }, timestamp }
  /// Boolean values indicate good electrode contact (>0.5 threshold)
  Stream<Map<String, dynamic>> get eegQualityStream => _signalEventsOf('IS_GOOD');
  
  /// Emits PPG quality data packets (boolean flags from IS_PPG_GOOD). Shape:
  /// { deviceId, type: 'IS_PPG_GOOD', payload: { timestamp, channels: { AMBIENT: bool, IR: bool, RED: bool } }, timestamp }
  Stream<Map<String, dynamic>> get ppgQualityStream => _signalEventsOf('IS_PPG_GOOD');
  
  /// Emits heart rate quality data packets (boolean flag from IS_HEART_GOOD). Shape:
  /// { deviceId, type: 'IS_HEART_GOOD', payload: { timestamp, channels: { HEART: bool } }, timestamp }
  Stream<Map<String, dynamic>> get heartQualityStream => _signalEventsOf('IS_HEART_GOOD');
  
  /// Emits artifacts detection data packets. Shape:
  /// { deviceId, type: 'ARTIFACTS', payload: { timestamp, headbandOn: bool, blink: bool, jawClench: bool }, timestamp }
  /// Boolean values indicate detection of various artifacts
  Stream<Map<String, dynamic>> get artifactsStream => _signalEventsOf('ARTIFACTS');
  
  /// Emits battery data packets. Shape:
  /// { deviceId, type: 'BATTERY', payload: { timestamp, battery_level: double }, timestamp }
  /// Battery level represents charge percentage remaining (0-100)
  Stream<Map<String, dynamic>> get batteryStream => _signalEventsOf('BATTERY');
  
  /// Emits fNIRS quality data packets. Currently aliased to artifacts stream.
  /// Shape: Same as artifactsStream
  /// Note: This is NOT optics signal quality - it's headband fit/blink/jaw clench detection.
  /// For optional derived optics quality metrics, use derivedOpticsQualityStream instead.
  Stream<Map<String, dynamic>> get fnirQualityStream => artifactsStream;

  /// Emits derived fNIRS quality metrics based on OPTICS signal analysis.
  /// Shape: { deviceId, channels: { OPTICS1: {qualityScore: 0..1, reason: 'saturation|noise|ok'} ... }, overallQualityScore, timestamp }
  /// Note: This is an optional enhancement that requires enableDerivedOpticsQuality() to be called
  Stream<OpticsQualityAssessment> get derivedOpticsQualityStream => _opticsQualityService.derivedQualityStream;

  // Per-device filtered streams
  Stream<Map<String, dynamic>> eegStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'EEG');
  }

  Stream<Map<String, dynamic>> ppgStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'PPG');
  }

  Stream<Map<String, dynamic>> fnirStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'OPTICS');
  }

  // Per-device filtered quality streams
  /// Emits EEG quality data packets for a specific device. Shape:
  /// { deviceId, type: 'IS_GOOD', payload: { timestamp, channels: { EEG1: bool, EEG2: bool, EEG3: bool, EEG4: bool } }, timestamp }
  Stream<Map<String, dynamic>> eegQualityStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'IS_GOOD');
  }

  /// Emits PPG quality data packets for a specific device. Shape:
  /// { deviceId, type: 'IS_PPG_GOOD', payload: { timestamp, channels: { AMBIENT: bool, IR: bool, RED: bool } }, timestamp }
  Stream<Map<String, dynamic>> ppgQualityStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'IS_PPG_GOOD');
  }

  /// Emits heart rate quality data packets for a specific device. Shape:
  /// { deviceId, type: 'IS_HEART_GOOD', payload: { timestamp, channels: { HEART: bool } }, timestamp }
  Stream<Map<String, dynamic>> heartQualityStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'IS_HEART_GOOD');
  }

  /// Emits artifacts detection data packets for a specific device. Shape:
  /// { deviceId, type: 'ARTIFACTS', payload: { timestamp, headbandOn: bool, blink: bool, jawClench: bool }, timestamp }
  Stream<Map<String, dynamic>> artifactsStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'ARTIFACTS');
  }

  /// Emits battery data packets for a specific device. Shape:
  /// { deviceId, type: 'BATTERY', payload: { timestamp, battery_level: double }, timestamp }
  /// Battery level represents charge percentage remaining (0-100)
  Stream<Map<String, dynamic>> batteryStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'BATTERY');
  }

  /// Emits fNIRS quality data packets for a specific device. Currently aliased to artifacts stream.
  /// Shape: Same as artifactsStreamFor
  /// Note: This is NOT optics signal quality - it's headband fit/blink/jaw clench detection.
  /// For optional derived optics quality metrics, use derivedOpticsQualityStreamFor instead.
  Stream<Map<String, dynamic>> fnirQualityStreamFor(String deviceId) => artifactsStreamFor(deviceId);

  // --- New EEG-Derived Data Streams ---
  /// Emits HSI precision data packets for a specific device. Shape:
  /// { deviceId, type: 'HSI_PRECISION', payload: { timestamp, channels: { EEG1: 'good'|'mediocre'|'poor'|'unknown', ... } }, timestamp }
  Stream<Map<String, dynamic>> hsiPrecisionStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) =>
      data['deviceId'] == deviceId && data['type'] == 'HSI_PRECISION');
  }

  /// Emits band powers data packets for a specific device. Shape:
  /// { deviceId, type: 'ALPHA_ABSOLUTE'|'ALPHA_RELATIVE'|'ALPHA_SCORE'|..., payload: { timestamp, channels: { EEG1: double, ... } }, timestamp }
  Stream<Map<String, dynamic>> bandPowersStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) {
      final type = data['type'] as String?;
      return data['deviceId'] == deviceId && 
             type != null && 
             (type.startsWith('ALPHA_') || type.startsWith('BETA_') || type.startsWith('DELTA_') || 
              type.startsWith('GAMMA_') || type.startsWith('THETA_'));
    });
  }

  /// Emits other EEG-derived data packets for a specific device. Shape:
  /// { deviceId, type: 'NOTCH_FILTERED_EEG'|'VARIANCE_EEG'|'VARIANCE_NOTCH_FILTERED_EEG', payload: { timestamp, channels: { EEG1: double, ... } }, timestamp }
  Stream<Map<String, dynamic>> eegDerivedStreamFor(String deviceId) {
    return _dataPacketEvents.where((data) {
      final type = data['type'] as String?;
      return data['deviceId'] == deviceId && 
             type != null && 
             (type == 'NOTCH_FILTERED_EEG' || type.startsWith('VARIANCE_'));
    });
  }

  /// Emits derived fNIRS quality metrics for a specific device based on OPTICS signal analysis.
  /// Shape: { deviceId, channels: { OPTICS1: {qualityScore: 0..1, reason: 'saturation|noise|ok'} ... }, overallQualityScore, timestamp }
  /// Note: This is an optional enhancement that requires enableDerivedOpticsQuality() to be called
  Stream<OpticsQualityAssessment> derivedOpticsQualityStreamFor(String deviceId) => 
      _opticsQualityService.derivedQualityStreamFor(deviceId);

  // Auto-reconnect management
  void startAutoReconnect(String deviceId, {RetryConfig? config}) {
    _retryManager.startAutoReconnect(deviceId, config: config);
  }

  void stopAutoReconnect(String deviceId) {
    _retryManager.stopAutoReconnect(deviceId);
  }

  void stopAllAutoReconnect() {
    _retryManager.stopAllAutoReconnect();
  }

  /// Get the retry manager for external access to retry statistics
  ConnectionRetryManager get retryManager => _retryManager;
}
