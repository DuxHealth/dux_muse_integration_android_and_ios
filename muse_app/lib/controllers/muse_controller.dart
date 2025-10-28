/// Controller facade for Muse SDK operations.
///
/// This module provides a high-level entry point to the dart API to the native code.
/// UI modules should use this facade to interact with the native code.
/// It implements the facade design pattern (https://en.wikipedia.org/wiki/Facade_pattern)
/// to simplify complex SDK operations and provides reactive streams for real-time UI updates.
/// The controller manages device discovery, connection lifecycle, signal acquisition,
/// and error handling with automatic retry mechanisms.
///
/// Key responsibilities:
/// - Device discovery and connection management
/// - Signal acquisition control (EEG, PPG, fNIR)
/// - Quality measurement and artifacts detection
/// - Preset configuration and signal support validation
/// - Error handling and automatic reconnection
/// - Reactive state management via streams

import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../services/muse_platform_channel.dart';
import '../models/preset_option.dart';
import '../services/logging_service.dart';
import '../services/connection_retry_manager.dart';
import '../services/connection_state_manager.dart';
import '../services/connection_error_handler.dart';
import '../services/preset_manager.dart';
import '../models/muse_device.dart';
import '../models/muse_error_event.dart';
import '../models/device_signal_state.dart';
import '../models/connection_state.dart';

/// High-level UI-friendly controller for Muse SDK operations.
///
/// This controller serves as the primary facade between the UI layer and the MusePlatformChannel.
/// Unlike MusePlatformChannel (which provides low-level platform communication), this controller
/// adds state management, business logic, error handling, and reactive streams optimized for UI usage.
///
/// ## Key Differences from MusePlatformChannel:
///
/// **MusePlatformChannel (Low-Level)**:
/// - Direct platform channel communication
/// - Raw data streams from native side
/// - Technical error messages
/// - Stateless operations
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
/// Use MuseController for all UI components and application features. Only use MusePlatformChannel
/// directly when building lower-level services or implementing custom business logic.
class MuseController {
  /// Creates a new Muse controller with the specified dependencies.
  ///
  /// The [channel] parameter provides the platform channel for native SDK communication.
  /// The [log] parameter provides the logging service for debug output.
  /// The [presetManager] parameter provides preset management operations.
  MuseController({
    required MusePlatformChannel channel,
    required LoggingService log,
    PresetManager? presetManager,
  }) : _channel = channel,
       _log = log,
       _presetManager = presetManager ?? PresetManager(channel: channel) {
    _retryManager = ConnectionRetryManager();
    _setupEventListeners();
    _setupRetryManager();
    _initializeStateManager();
  }

  /// Creates a new Muse controller with default dependencies.
  ///
  /// This factory constructor creates a controller with default service instances,
  /// hiding the service layer dependencies from the UI layer.
  factory MuseController.createDefault() {
    final channel = MusePlatformChannel();
    return MuseController(
      channel: channel,
      log: LoggingService(),
      presetManager: PresetManager(channel: channel),
    );
  }

  final MusePlatformChannel _channel;
    final LoggingService _log;
    final PresetManager _presetManager;
    
    // Simple EEG recording
    File? _eegFile;

  // === Stream Controllers ===
  final StreamController<List<MuseDevice>> _devicesController =
      StreamController<List<MuseDevice>>.broadcast();
  final StreamController<String> _statusController =
      StreamController<String>.broadcast();
  final StreamController<String?> _errorMessageController =
      StreamController<String?>.broadcast();
  final StreamController<Map<String, DeviceSignalState>> _signalsController =
      StreamController<Map<String, DeviceSignalState>>.broadcast();
  final StreamController<ConnectionRetryAttempt> _retryAttemptsController =
      StreamController<ConnectionRetryAttempt>.broadcast();
  final StreamController<String> _scanStatusController =
      StreamController<String>.broadcast();

  // === Internal State ===
  bool _isInitialized = false;
  bool _isScanning = false;
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';
  String? _lastError;
  // Scan retry logic moved to ConnectionRetryManager

  // Retry management
  late final ConnectionRetryManager _retryManager;

  // Connection state management
  final ConnectionStateManager _stateManager = ConnectionStateManager();

  // Error handling
  final ConnectionErrorHandler _errorHandler = ConnectionErrorHandler();

  /// Getter for testing access to state manager
  ConnectionStateManager get stateManagerForTesting => _stateManager;

  /// Getter for testing access to retry manager
  ConnectionRetryManager get retryManagerForTesting => _retryManager;

  /// Getter for testing access to error handler
  ConnectionErrorHandler get errorHandlerForTesting => _errorHandler;

  // Per-device signal state
  final Map<String, DeviceSignalState> _deviceSignals = {};

  // === Public Streams ===
  /// Stream of discovered devices.
  Stream<List<MuseDevice>> get devices$ => _devicesController.stream;

  /// Stream of status messages.
  Stream<String> get status$ => _statusController.stream;

  /// Stream of error messages (null when no error).
  Stream<String?> get errorMessage$ => _errorMessageController.stream;

  /// Stream of per-device signal states.
  Stream<Map<String, DeviceSignalState>> get signals$ =>
      _signalsController.stream;

  /// Stream of retry attempts for auto-reconnect.
  Stream<ConnectionRetryAttempt> get retryAttempts$ =>
      _retryAttemptsController.stream;

  /// Stream of scan status messages (UI-ready).
  Stream<String> get scanStatus$ => _scanStatusController.stream;

  // === Public State Getters ===
  /// Current scanning state.
  bool get isScanning => _isScanning;

  // === Public Commands ===
  /// Initialize the Muse SDK.
  ///
  /// Returns true if initialization was successful, false if permissions are needed.
  Future<bool> initialize() async {
    _log.info('Initializing Muse SDK...');
    _updateStatus('Initializing...');

    final bool success = await _channel.initializeSDK();

    if (!success) {
      _updateStatus('Waiting for permissions...');
      // The native side will request permissions and re-initialize automatically
      return false;
    }

    _isInitialized = success;
    _updateStatus(success ? 'SDK Initialized' : 'Initialization Failed');
    _log.info('Muse SDK initialization result: $success');
    return success;
  }

  /// Start device discovery scan.
  ///
  /// Initiates a Bluetooth scan to discover nearby Muse EEG devices. The scan
  /// will continue until manually stopped or until devices are found. Discovered
  /// devices are emitted through the devices$ stream.
  ///
  /// Requires the SDK to be initialized first. Automatically handles retry logic
  /// for failed scan operations.
  ///
  /// Returns a Future that completes when the scan is initiated.
  Future<void> startScan() async {
    if (!_isInitialized) {
      _handleError('Please initialize SDK first', isRecoverable: false);
      return;
    }

    try {
      _log.info('Starting device scan...');
      await _channel.startDeviceScan();
    } catch (e) {
      _handleError('Scan operation failed: $e');
    }
  }

  /// Stop device discovery scan.
  ///
  /// Terminates the active device discovery scan and resets the retry counter.
  /// This should be called when device discovery is no longer needed or when
  /// switching to a different operation mode.
  ///
  /// Returns a Future that completes when the scan is stopped.
  Future<void> stopScan() async {
    try {
      _log.info('Stopping device scan...');
      await _channel.stopDeviceScan();
      _retryManager
          .resetScanRetryCount(); // Reset retry count when manually stopping
    } catch (e) {
      _handleError('Stop scan operation failed: $e');
    }
  }

  /// Connect to a specific device.
  ///
  /// Establishes a connection to the specified Muse EEG device. The connection
  /// process includes state management, automatic retry on failure, and real-time
  /// status updates through the status$ stream.
  ///
  /// If the connection fails, automatic reconnection will be attempted based on
  /// the configured retry policy. The device must be in range and not connected
  /// to another application.
  ///
  /// [deviceId] The unique identifier of the device to connect to.
  ///
  /// Returns a Future that completes when the connection attempt is initiated.
  Future<void> connect(String deviceId) async {
    try {
      _log.info('Initiating connection to device: $deviceId');

      // Update device state immediately to show connecting
      _updateDeviceConnectionState(deviceId, 'CONNECTING');
      _updateStatus('Connecting to device...');

      await _channel.connectDevice(deviceId);
      _log.info('Native connectDevice completed for device: $deviceId');

      // Note: Don't update state here - wait for connection status event
    } catch (e) {
      _log.error('Connection failed for device $deviceId: $e');

      // Start auto-reconnect for this device
      _startAutoReconnect(deviceId);

      // Revert to previous state on error
      _updateDeviceConnectionState(deviceId, 'DISCONNECTED');
      _handleError(
        'Connection failed: $e\n\nSuggestion: Ensure the device is nearby and not connected to another app.',
      );
    }
  }

  /// Disconnect from a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device to disconnect from.
  Future<void> disconnect(String deviceId) async {
    try {
      // Stop auto-reconnect for this device
      _stopAutoReconnect(deviceId);

      // Update device state immediately to show disconnecting
      _updateDeviceConnectionState(deviceId, 'DISCONNECTING');
      _updateStatus('Disconnecting from device...');

      await _channel.disconnectDevice(deviceId);

      // Note: Don't update state here - wait for connection status event
    } catch (e) {
      // Revert to previous state on error
      _updateDeviceConnectionState(deviceId, 'CONNECTED');
      _handleError(
        'Disconnection failed: $e\n\nSuggestion: Try force-closing the app if the device remains connected.',
      );
    }
  }

  // === Signal Control Commands ===
  /// Start EEG signal acquisition for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  ///
  /// Returns true if successful, false if signal is not supported or other error.
  Future<bool> startEeg(String deviceId) async {
    try {
      // Validate signal support before starting
      if (!canStartSignal(deviceId, 'eeg')) {
        final state = _deviceSignals[deviceId];
        _log.warn(
          'Cannot start EEG: not supported by current preset (${state?.currentPreset ?? "None"}) for device $deviceId',
        );
        return false;
      }

      _log.info('Starting EEG for $deviceId');
      if (!await _ensureTxOn(deviceId)) return false;
      final ok = await _channel.startEeg(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isEegActive = true;
          state.eegCount = 0;
          _signalsController.add(Map.from(_deviceSignals));
          
          // Start simple EEG recording
          await _startEegRecording(deviceId);
        }
        return true;
      }
      return false;
    } catch (e) {
      _log.error('Failed to start EEG for device $deviceId: $e');
      return false;
    }
  }

  /// Stop EEG signal acquisition for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopEeg(String deviceId) async {
    _log.info('Stopping EEG for $deviceId');
    
    // Stop EEG recording
    await _stopEegRecording();
    
    final ok = await _channel.stopEeg(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isEegActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
      await _maybeTxOff(deviceId);
    }
  }

  /// Start PPG signal acquisition for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  ///
  /// Returns true if successful, false if signal is not supported or other error.
  Future<bool> startPpg(String deviceId) async {
    try {
      // Validate signal support before starting
      if (!canStartSignal(deviceId, 'ppg')) {
        final state = _deviceSignals[deviceId];
        _log.warn(
          'Cannot start PPG: not supported by current preset (${state?.currentPreset ?? "None"}) for device $deviceId',
        );
        return false;
      }

      _log.info('Starting PPG for $deviceId');
      if (!await _ensureTxOn(deviceId)) return false;
      final ok = await _channel.startPpg(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isPpgActive = true;
          state.ppgCount = 0;
          _signalsController.add(Map.from(_deviceSignals));
        }
        return true;
      }
      return false;
    } catch (e) {
      _log.error('Failed to start PPG for device $deviceId: $e');
      return false;
    }
  }

  /// Stop PPG signal acquisition for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopPpg(String deviceId) async {
    _log.info('Stopping PPG for $deviceId');
    final ok = await _channel.stopPpg(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isPpgActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
      await _maybeTxOff(deviceId);
    }
  }

  /// Start fNIR signal acquisition for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  ///
  /// Returns true if successful, false if signal is not supported or other error.
  Future<bool> startFnir(String deviceId) async {
    try {
      // Validate signal support before starting
      if (!canStartSignal(deviceId, 'optics')) {
        final state = _deviceSignals[deviceId];
        _log.warn(
          'Cannot start fNIR: not supported by current preset (${state?.currentPreset ?? "None"}) for device $deviceId',
        );
        return false;
      }

      _log.info('Starting fNIR for $deviceId');
      if (!await _ensureTxOn(deviceId)) return false;
      final ok = await _channel.startFnir(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isFnirActive = true;
          state.fnirCount = 0;
          _signalsController.add(Map.from(_deviceSignals));
        }
        return true;
      }
      return false;
    } catch (e) {
      _log.error('Failed to start fNIR for device $deviceId: $e');
      return false;
    }
  }

  /// Stop fNIR signal acquisition for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopFnir(String deviceId) async {
    _log.info('Stopping fNIR for $deviceId');
    final ok = await _channel.stopFnir(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isFnirActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
      await _maybeTxOff(deviceId);
    }
  }

  // === Quality Measurement Commands ===
  /// Start EEG quality measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startEegQuality(String deviceId) async {
    try {
      _log.info('Starting EEG quality measurement for $deviceId');
      final ok = await _channel.startEegQuality(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isEegQualityActive = true;
          state.eegQualityCount = 0;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error(
        'Failed to start EEG quality measurement for device $deviceId: $e',
      );
    }
  }

  /// Stop EEG quality measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopEegQuality(String deviceId) async {
    _log.info('Stopping EEG quality measurement for $deviceId');
    final ok = await _channel.stopEegQuality(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isEegQualityActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  /// Start PPG quality measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startPpgQuality(String deviceId) async {
    try {
      _log.info('Starting PPG quality measurement for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _channel.startPpgQuality(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isPpgQualityActive = true;
          state.ppgQualityCount = 0;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error(
        'Failed to start PPG quality measurement for device $deviceId: $e',
      );
    }
  }

  /// Stop PPG quality measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopPpgQuality(String deviceId) async {
    _log.info('Stopping PPG quality measurement for $deviceId');
    final ok = await _channel.stopPpgQuality(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isPpgQualityActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  /// Start fNIR quality measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startFnirQuality(String deviceId) async {
    try {
      _log.info('Starting fNIR quality measurement for $deviceId');
      final ok = await _channel.startFnirQuality(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isFnirQualityActive = true;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error(
        'Failed to start fNIR quality measurement for device $deviceId: $e',
      );
    }
  }

  /// Stop fNIR quality measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopFnirQuality(String deviceId) async {
    _log.info('Stopping fNIR quality measurement for $deviceId');
    final ok = await _channel.stopFnirQuality(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isFnirQualityActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  /// Start artifacts detection for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startArtifacts(String deviceId) async {
    try {
      _log.info('Starting artifacts detection for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _channel.startArtifacts(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isArtifactsActive = true;
          state.artifactsCount = 0;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error(
        'Failed to start artifacts detection for device $deviceId: $e',
      );
    }
  }

  /// Stop artifacts detection for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopArtifacts(String deviceId) async {
    _log.info('Stopping artifacts detection for $deviceId');
    final ok = await _channel.stopArtifacts(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isArtifactsActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  // === EEG-Derived Data Commands ===
  /// Start HSI precision measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startHsiPrecision(String deviceId) async {
    try {
      _log.info('Starting HSI precision measurement for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _channel.startHsiPrecision(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isHsiPrecisionActive = true;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error(
        'Failed to start HSI precision measurement for device $deviceId: $e',
      );
    }
  }

  /// Stop HSI precision measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopHsiPrecision(String deviceId) async {
    _log.info('Stopping HSI precision measurement for $deviceId');
    final ok = await _channel.stopHsiPrecision(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isHsiPrecisionActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  /// Start band powers measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startBandPowers(String deviceId) async {
    try {
      _log.info('Starting band powers measurement for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _channel.startBandPowers(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isBandPowersActive = true;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error(
        'Failed to start band powers measurement for device $deviceId: $e',
      );
    }
  }

  /// Stop band powers measurement for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopBandPowers(String deviceId) async {
    _log.info('Stopping band powers measurement for $deviceId');
    final ok = await _channel.stopBandPowers(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isBandPowersActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  /// Start EEG-derived measurements for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startEegDerived(String deviceId) async {
    try {
      _log.info('Starting EEG-derived measurements for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _channel.startEegDerived(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isEegDerivedActive = true;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error(
        'Failed to start EEG-derived measurements for device $deviceId: $e',
      );
    }
  }

  /// Stop EEG-derived measurements for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopEegDerived(String deviceId) async {
    _log.info('Stopping EEG-derived measurements for $deviceId');
    final ok = await _channel.stopEegDerived(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isEegDerivedActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  /// Start quantization measurements for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> startQuantization(String deviceId) async {
    try {
      _log.info('Starting quantization measurements for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _channel.startQuantization(deviceId);
      if (ok) {
        final state = _deviceSignals[deviceId];
        if (state != null) {
          state.isQuantizationActive = true;
          _signalsController.add(Map.from(_deviceSignals));
        }
      }
    } catch (e) {
      _log.error('Failed to start quantization for $deviceId: $e');
    }
  }

  /// Stop quantization measurements for a specific device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> stopQuantization(String deviceId) async {
    _log.info('Stopping quantization measurements for $deviceId');
    final ok = await _channel.stopQuantization(deviceId);
    if (ok) {
      final state = _deviceSignals[deviceId];
      if (state != null) {
        state.isQuantizationActive = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  // === Preset Management Commands ===
  /// Get supported presets for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  ///
  /// Returns a list of supported preset options.
  Future<List<PresetOption>> getSupportedPresets(String deviceId) async {
    try {
      _log.info('Fetching supported presets for $deviceId');
      final device = _devices.firstWhere(
        (d) => d.id == deviceId,
        orElse: () => throw StateError('Device not found'),
      );
      return _presetManager.getSupportedPresets(
        deviceId,
        device.model ?? 'UNKNOWN',
      );
    } catch (e) {
      _log.error('Failed to fetch supported presets for device $deviceId: $e');
      return [];
    }
  }

  /// Get current preset for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  ///
  /// Returns the current preset name, or null if not set.
  Future<String?> getCurrentPreset(String deviceId) async {
    try {
      _log.info('Fetching current preset for $deviceId');
      return await _presetManager.getCurrentPreset(deviceId);
    } catch (e) {
      _log.error('Failed to fetch current preset for device $deviceId: $e');
      return null;
    }
  }

  /// Set preset for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  /// [presetName] The name of the preset to set.
  ///
  /// Returns true if successful, false otherwise.
  Future<bool> setPreset(String deviceId, String presetName) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return false;

    try {
      _log.info('Setting preset $presetName for $deviceId');

      // Set applying preset state and emit to UI
      state.isApplyingPreset = true;
      _signalsController.add(Map.from(_deviceSignals));

      final success = await _presetManager.setPreset(deviceId, presetName);

      if (success) {
        // Update device signal state
        state.currentPreset = presetName;
        // Update signal support based on new preset
        final preset =
            _presetManager.getPresetInfo(presetName) ??
            PresetOption.fromMap({});
        state.updateSignalSupport(preset);

        // Automatically stop unsupported signals
        await _stopUnsupportedSignals(deviceId, preset);
      }

      return success;
    } catch (e) {
      _log.error('Failed to set preset $presetName for device $deviceId: $e');
      return false;
    } finally {
      // Always reset applying preset state and emit to UI
      state.isApplyingPreset = false;
      _signalsController.add(Map.from(_deviceSignals));
    }
  }

  /// Fetch and update preset information for a device.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  Future<void> fetchPresetInfo(String deviceId) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return;

    try {
      _log.info('Fetching preset info for $deviceId');

      // Fetch available presets and current preset in parallel
      final device = _devices.firstWhere(
        (d) => d.id == deviceId,
        orElse: () => throw StateError('Device not found'),
      );
      final results = await Future.wait([
        Future.value(
          _presetManager.getSupportedPresets(
            deviceId,
            device.model ?? 'UNKNOWN',
          ),
        ),
        _presetManager.getCurrentPreset(deviceId),
      ]);

      state.availablePresets = results[0] as List<PresetOption>;
      state.currentPreset = results[1] as String?;

      // Handle "None" preset case - treat as no preset set (default EEG support)
      if (state.currentPreset == "None" || state.currentPreset == null) {
        state.updateSignalSupport(null); // This will default to EEG support
      } else {
        // Debug: Log the current preset and available presets
        _log.debug('Current preset: ${state.currentPreset}');
        _log.debug(
          'Available presets: ${state.availablePresets.map((p) => p.name).toList()}',
        );

        final foundPreset = state.availablePresets.firstWhere(
          (preset) => preset.name == state.currentPreset,
          orElse: () => PresetOption.fromMap({}),
        );

        _log.debug(
          'Found preset: ${foundPreset.name}, supportsEeg: ${foundPreset.supportsEeg}',
        );
        state.updateSignalSupport(foundPreset);
      }

      _signalsController.add(Map.from(_deviceSignals));
    } catch (e) {
      _log.error('Failed to fetch preset info for device $deviceId: $e');
    }
  }

  /// Check if a signal can be started for a device based on current preset.
  ///
  /// Validates whether a specific signal type can be started for the given device
  /// based on the current preset configuration. Different presets support different
  /// signal types (EEG, PPG, fNIR, etc.).
  ///
  /// [deviceId] The unique identifier of the device.
  /// [signalType] The type of signal to check ('eeg', 'ppg', 'optics', etc.).
  ///
  /// Returns true if the signal can be started, false otherwise.
  bool canStartSignal(String deviceId, String signalType) {
    final state = _deviceSignals[deviceId];
    if (state == null) return false;

    // Use DeviceSignalState's signal support instead of PresetManager
    // This properly handles null presets (defaults to EEG support)
    return state.isSignalSupported(signalType);
  }

  /// Get error message for unsupported signal.
  ///
  /// [deviceId] The unique identifier of the device.
  /// [signalType] The type of signal that's not supported.
  ///
  /// Returns an error message string, or null if signal is supported.
  String? getUnsupportedSignalError(String deviceId, String signalType) {
    if (canStartSignal(deviceId, signalType)) return null;

    final state = _deviceSignals[deviceId];
    final presetName = state?.currentPreset ?? "None";
    return 'Cannot start $signalType: not supported by current preset ($presetName)';
  }

  /// Get scan retry status information.
  ///
  /// Returns a map with scan retry status information.
  Map<String, dynamic> getScanRetryStatus() {
    return _retryManager.getScanRetryStatus();
  }

  /// Get retry statistics for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  ///
  /// Returns a map with retry statistics for the device.
  Map<String, dynamic> getDeviceRetryStats(String deviceId) {
    return _retryManager.getRetryStats(deviceId);
  }

  /// Get all retry statistics.
  ///
  /// Returns a map with retry statistics for all devices.
  Map<String, dynamic> getAllRetryStats() {
    return _retryManager.getAllRetrySummary();
  }

  /// Get error statistics for a specific device.
  ///
  /// [deviceId] The unique identifier of the device.
  ///
  /// Returns a map with error statistics for the device.
  Map<String, dynamic> getDeviceErrorStats(String deviceId) {
    return _errorHandler.getDeviceErrorStats(deviceId);
  }

  /// Get all error statistics.
  ///
  /// Returns a map with error statistics for all devices.
  Map<String, dynamic> getAllErrorStats() {
    return _errorHandler.getAllErrorSummary();
  }

  // === Private Preset Helper Methods ===
  /// Automatically stop signals that are no longer supported by the current preset.
  ///
  /// The [deviceId] parameter specifies the unique identifier of the device.
  /// The [newPreset] parameter specifies the new preset that was just applied.
  Future<void> _stopUnsupportedSignals(
    String deviceId,
    PresetOption newPreset,
  ) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return;

    try {
      _log.info(
        'Checking for unsupported signals after preset change to ${newPreset.name} for device $deviceId',
      );

      // Stop EEG if no longer supported
      if (state.isEegActive && !newPreset.supportsEeg) {
        _log.info(
          'Stopping EEG for $deviceId: no longer supported by preset ${newPreset.name}',
        );
        await stopEeg(deviceId);
      }

      // Stop PPG if no longer supported
      if (state.isPpgActive && !newPreset.supportsPpg) {
        _log.info(
          'Stopping PPG for $deviceId: no longer supported by preset ${newPreset.name}',
        );
        await stopPpg(deviceId);
      }

      // Stop FNIR if no longer supported
      if (state.isFnirActive && !newPreset.supportsOptics) {
        _log.info(
          'Stopping FNIR for $deviceId: no longer supported by preset ${newPreset.name}',
        );
        await stopFnir(deviceId);
      }
    } catch (e) {
      _log.error('Failed to stop unsupported signals for device $deviceId: $e');
    }
  }

  /// Dispose of the controller and clean up resources.
  Future<void> dispose() async {
    _log.info('Disposing MuseController...');

    // Dispose retry manager
    _retryManager.dispose();

    // Cancel all stream subscriptions
    for (final state in _deviceSignals.values) {
      _teardownDeviceSubscriptions(state);
    }

    // Close stream controllers
    await _devicesController.close();
    await _statusController.close();
    await _errorMessageController.close();
    await _signalsController.close();
    await _retryAttemptsController.close();
    await _scanStatusController.close();
  }

  // === Private Event Handling ===
  void _setupRetryManager() {
    // Attach retry manager to platform channel streams
    _retryManager.attachStreams(
      errorStream: _channel.errorStream,
      connectionStatusStream: _channel.connectionStatusStream,
      reconnect: _reconnectDevice,
    );

    // Forward retry attempts to our stream
    _retryManager.attemptsStream.listen((attempt) {
      _retryAttemptsController.add(attempt);
    });

    _log.info('Retry manager initialized');
  }

  void _initializeStateManager() {
    _log.info('Initializing connection state manager...');
    // Initialize the state manager asynchronously
    _stateManager.initialize().catchError((error) {
      _log.error('Failed to initialize connection state manager: $error');
    });
  }

  void _setupEventListeners() {
    _log.info('Setting up event listeners...');

    // Enhanced error handling for error events
    _channel.errorEventsStream.listen(
      (eventString) {
        _handleError('Platform Error: $eventString');
      },
      onError: (error) {
        _handleError('Stream Error: $error');
      },
    );

    // Listen to typed error events for auto-reconnect
    _channel.errorStream.listen(
      (errorEvent) {
        _handleTypedError(errorEvent);
      },
      onError: (error) {
        _log.error('Error stream error: $error');
      },
    );

    // Listen to all events from the platform
    _channel.eventsStream.listen(
      (event) {
        _handleEvent(event);
      },
      onError: (error) {
        _handleError('Event Stream Error: $error');
      },
    );

    // Note: Retry attempts are now handled by the ConnectionRetryManager
    // and forwarded to our stream in _setupRetryManager()
  }

  /// Public method for testing event handling
  void handleEventForTesting(dynamic event) {
    _handleEvent(event);
  }

  void _handleEvent(dynamic event) {
    try {
      if (event is Map) {
        // Convert Map<Object?, Object?> to Map<String, dynamic> if needed
        final Map<String, dynamic> safeEvent = event is Map<String, dynamic>
            ? event
            : Map<String, dynamic>.fromEntries(
                event.entries.map(
                  (entry) => MapEntry(entry.key.toString(), entry.value),
                ),
              );

        final eventType = safeEvent['type'] as String?;

        // Debug: Log all events to see what's being received
        if (eventType == 'dataPacket') {
          print('🔍 Received dataPacket event: $safeEvent');
          final payload = safeEvent['payload'] as Map<String, dynamic>?;
          if (payload != null) {
            final packetType = payload['type'] as String?;
            if (packetType == 'IS_GOOD') {
              print('🔍 IS_GOOD packet received: $safeEvent');
            }
          }
        }

        switch (eventType) {
          case 'deviceDiscovery':
            _handleDeviceDiscovery(safeEvent);
            break;

          case 'scanStatus':
            _handleScanStatus(safeEvent);
            break;

          case 'connectionStatus':
            _handleConnectionStatus(safeEvent);
            break;

          case 'connectionError':
          case 'scanError':
          case 'discoveryError':
            _handleOperationError(safeEvent);
            break;

          case 'dataPacket':
            // Signal/quality data is handled by stream APIs; ignore here to avoid log spam
            break;

          case 'permissionStatus':
            // Handle permission status events (e.g., Bluetooth permissions)
            _handlePermissionStatus(safeEvent);
            break;

          default:
            _log.warn('Unknown event type: $eventType');
        }
      }
    } catch (e) {
      _handleError('Event processing error: $e');
    }
  }

  void _handleDeviceDiscovery(Map<String, dynamic> event) {
    try {
      _log.debug('_handleDeviceDiscovery called with event: $event');
      final data = event['data'];
      if (data is! Map) {
        _log.warn('Device discovery data is not a Map: $data');
        return;
      }

      // Convert data to Map<String, dynamic> if needed
      final Map<String, dynamic> safeData = data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.fromEntries(
              data.entries.map(
                (entry) => MapEntry(entry.key.toString(), entry.value),
              ),
            );

      final devices = safeData['devices'] as List<dynamic>? ?? [];
      final scanActive = safeData['scanActive'] as bool? ?? false;

      _log.debug(
        'Raw device discovery data - devices count: ${devices.length}, scanActive: $scanActive',
      );
      _log.debug('Raw devices list: $devices');

      _devices = devices
          .map((device) {
            _log.debug('Processing device: $device');
            // Convert each device to Map<String, dynamic> before passing to MuseDevice.fromMap
            if (device is Map<String, dynamic>) {
              final museDevice = MuseDevice.fromMap(device);
              _log.debug(
                'Created MuseDevice from Map<String, dynamic>: ${museDevice.id}',
              );
              return museDevice;
            } else if (device is Map) {
              final safeDevice = Map<String, dynamic>.fromEntries(
                device.entries.map(
                  (entry) => MapEntry(entry.key.toString(), entry.value),
                ),
              );
              final museDevice = MuseDevice.fromMap(safeDevice);
              _log.debug('Created MuseDevice from Map: ${museDevice.id}');
              return museDevice;
            } else {
              _log.warn('Device is not a Map: $device');
              return null;
            }
          })
          .where((device) => device != null)
          .cast<MuseDevice>()
          .toList();

      _log.debug('Processed devices count: ${_devices.length}');
      _log.debug('Device IDs: ${_devices.map((d) => d.id).toList()}');

      _isScanning = scanActive;
      _retryManager
          .resetScanRetryCount(); // Reset retry count on successful discovery

      // Emit updated devices
      _log.debug('Emitting devices to stream...');
      _devicesController.add(_devices);
      _log.info(
        'Device discovery: Found ${_devices.length} devices, scan active: $scanActive',
      );
    } catch (e) {
      _log.error('Device discovery processing error: $e');
      _handleError('Device discovery processing error: $e');
    }
  }

  void _handleScanStatus(Map<String, dynamic> event) {
    try {
      _log.debug('_handleScanStatus called with event: $event');
      final data = event['data'];
      if (data is! Map) {
        _log.warn('Scan status data is not a Map: $data');
        return;
      }

      // Convert data to Map<String, dynamic> if needed
      final Map<String, dynamic> safeData = data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.fromEntries(
              data.entries.map(
                (entry) => MapEntry(entry.key.toString(), entry.value),
              ),
            );

      final status = safeData['status'] as String;
      final message = safeData['message'] as String;
      final timestamp = safeData['timestamp'] as int?;

      _log.debug(
        'Scan status data - status: $status, message: $message, timestamp: $timestamp',
      );

      _isScanning = status == 'started';
      _log.debug('Updated _isScanning to: $_isScanning');
      _updateStatus(message);

      if (status == 'started') {
        _retryManager
            .resetScanRetryCount(); // Reset retry count when scan starts
        _updateScanStatus('Ready to scan');
        _log.debug('Scan started - reset retry count and updated scan status');
      } else if (status == 'stopped') {
        _updateScanStatus('Ready to scan');
        _log.debug('Scan stopped - updated scan status');
      }

      _log.info('Scan status: $status - $message');
    } catch (e) {
      _log.error('Scan status processing error: $e');
      _handleError('Scan status processing error: $e');
    }
  }

  void _handleConnectionStatus(Map<String, dynamic> event) {
    try {
      _log.debug('_handleConnectionStatus called with event: $event');
      final Map<String, dynamic> safeEvent = event;

      final data = safeEvent['data'];
      if (data is! Map) {
        _log.warn('Connection status data is not a Map: $data');
        return;
      }

      // Convert data to Map<String, dynamic> if needed
      final Map<String, dynamic> safeData = data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.fromEntries(
              data.entries.map(
                (entry) => MapEntry(entry.key.toString(), entry.value),
              ),
            );

      final deviceId = safeData['id'] as String;
      final connectionState = safeData['connectionState'] as String;
      final message = safeData['message'] as String?;
      final timestamp = safeData['timestamp'] as int?;

      _log.debug(
        'Connection status data - deviceId: $deviceId, state: $connectionState, message: $message, timestamp: $timestamp',
      );

      _log.info(
        'Connection status received: $connectionState for device $deviceId',
      );

      _log.debug('Updating device connection state...');
      _updateDeviceConnectionState(deviceId, connectionState);

      // Update connection state manager
      final stateEnum = _mapStringToConnectionState(connectionState);
      _stateManager
          .updateDeviceState(
            deviceId,
            stateEnum,
            reason: 'Platform connection status update',
            metadata: {'platformState': connectionState},
          )
          .catchError((error) {
            _log.error(
              'Failed to update device state in state manager: $error',
            );
            return false; // Return false to indicate failure
          });

      // Update status message
      final device = _devices.firstWhere(
        (d) => d.id == deviceId,
        orElse: () => throw StateError('Device not found'),
      );
      if (connectionState == 'CONNECTED') {
        _updateStatus('Connected to ${device.name}');
        // Stop auto-reconnect when device successfully connects
        _stopAutoReconnect(deviceId);
      } else if (connectionState == 'DISCONNECTED') {
        _updateStatus('Disconnected from ${device.name}');
      } else if (connectionState == 'CONNECTING') {
        _updateStatus('Connecting to ${device.name}...');
      } else if (connectionState == 'DISCONNECTING') {
        _updateStatus('Disconnecting from ${device.name}...');
      }

      // Maintain per-device signal state and subscriptions
      if (connectionState == 'CONNECTED') {
        _ensureDeviceSignalState(deviceId);
        _ensureDeviceSubscriptions(deviceId);
        // Fetch device info to get accurate battery level
        _fetchDeviceInfo(deviceId);
        // Fetch preset info to determine signal support
        fetchPresetInfo(deviceId);
      } else if (connectionState == 'DISCONNECTED') {
        _teardownDeviceSubscriptions(_deviceSignals[deviceId]);
        _deviceSignals.remove(deviceId);
      }

      // Emit updated signals
      _signalsController.add(Map.from(_deviceSignals));
    } catch (e) {
      _handleError('Connection status processing error: $e');
    }
  }

  void _handlePermissionStatus(Map<String, dynamic> event) {
    try {
      _log.debug('_handlePermissionStatus called with event: $event');
      final data = event['data'];
      if (data is! Map) {
        _log.warn('Permission status data is not a Map: $data');
        return;
      }

      final Map<String, dynamic> safeData = data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.fromEntries(
              data.entries.map(
                (entry) => MapEntry(entry.key.toString(), entry.value),
              ),
            );

      final permissionType = safeData['permissionType'] as String?;
      final isGranted = safeData['isGranted'] as bool?;
      final message = safeData['message'] as String?;

      _log.info(
        'Permission status: $permissionType = ${isGranted == true ? 'granted' : 'denied'}${message != null ? ' - $message' : ''}',
      );

      // Update status if permission is denied
      if (isGranted == false) {
        _updateStatus('Permission denied: $permissionType');
      }
    } catch (e) {
      _handleError('Permission status processing error: $e');
    }
  }

  void _handleOperationError(Map<String, dynamic> event) {
    try {
      final dataVal = event['data'];
      if (dataVal is! Map) {
        _log.warn('Operation error data is not a Map: $dataVal');
        return;
      }
      final Map<String, dynamic> data = dataVal is Map<String, dynamic>
          ? dataVal
          : Map<String, dynamic>.fromEntries(
              dataVal.entries.map(
                (entry) => MapEntry(entry.key.toString(), entry.value),
              ),
            );

      // Delegate error handling to ConnectionErrorHandler
      final processedError = _errorHandler.handleOperationError(data);

      _handleError(
        processedError.completeMessage,
        isRecoverable: processedError.isRecoverable,
      );
    } catch (e) {
      _handleError('Error processing operation error: $e');
    }
  }

  // === Private Helper Methods ===
  void _updateStatus(String status) {
    _status = status;
    _statusController.add(_status);
  }

  void _updateScanStatus(String scanStatus) {
    _scanStatusController.add(scanStatus);
  }

  /// Maps platform connection state strings to ConnectionState enum values
  ConnectionState _mapStringToConnectionState(String connectionState) {
    switch (connectionState.toUpperCase()) {
      case 'CONNECTED':
        return ConnectionState.connected;
      case 'CONNECTING':
        return ConnectionState.connecting;
      case 'DISCONNECTED':
        return ConnectionState.disconnected;
      case 'DISCONNECTING':
        return ConnectionState.transitioning;
      case 'FAILED':
        return ConnectionState.failed;
      case 'RECONNECTING':
        return ConnectionState.reconnecting;
      default:
        _log.warn(
          'Unknown connection state: $connectionState, defaulting to disconnected',
        );
        return ConnectionState.disconnected;
    }
  }

  void _updateDeviceConnectionState(String deviceId, String connectionState) {
    final deviceIndex = _devices.indexWhere((d) => d.id == deviceId);
    if (deviceIndex != -1) {
      _devices[deviceIndex] = _devices[deviceIndex].copyWith(
        connectionState: connectionState,
        isConnected: connectionState == 'CONNECTED',
        // Add connection timestamps
        connectionStartTime: connectionState == 'CONNECTED'
            ? DateTime.now()
            : _devices[deviceIndex].connectionStartTime,
        lastConnectionTime: DateTime.now(),
      );

      // Emit updated devices
      _devicesController.add(_devices);
    } else {
      _log.warn('Device with ID $deviceId not found in device list');
    }
  }

  void _handleError(String errorMessage, {bool isRecoverable = true}) {
    // Delegate error handling to ConnectionErrorHandler
    final processedError = _errorHandler.handleError(
      errorMessage: errorMessage,
      isRecoverable: isRecoverable,
    );

    _lastError = processedError.completeMessage;
    _updateStatus(processedError.userFriendlyMessage);

    // Emit error
    _errorMessageController.add(_lastError);

    // Auto-recovery for scan errors
    if (processedError.isRecoverable && _isScanning) {
      _retryManager.scheduleScanRetry(() => _channel.startDeviceScan());
    }

    // Log error for debugging
    _log.error('Muse Controller Error: ${processedError.originalMessage}');
  }

  void _handleTypedError(MuseErrorEvent errorEvent) {
    final deviceId = errorEvent.deviceId;
    if (deviceId == null) return;

    // Delegate error handling to ConnectionErrorHandler
    _errorHandler.handleTypedError(errorEvent);

    // Log the error
    _log.error(
      'Typed Error: ${errorEvent.code} - ${errorEvent.message} for device $deviceId',
    );

    // Note: Auto-reconnect is now handled by the ConnectionRetryManager
    // which automatically listens to error events and manages retry logic
  }

  /// Reconnect callback for the retry manager
  Future<bool> _reconnectDevice(String deviceId) async {
    try {
      final success = await _channel.connectDevice(deviceId);
      return success;
    } catch (e) {
      _log.error('Reconnect attempt failed for device $deviceId: $e');
      return false;
    }
  }

  void _startAutoReconnect(String deviceId) {
    _retryManager.startAutoReconnect(deviceId);
    _log.info('Started auto-reconnect for device $deviceId');
  }

  void _stopAutoReconnect(String deviceId) {
    _retryManager.stopAutoReconnect(deviceId);
    _log.info('Stopped auto-reconnect for device $deviceId');
  }

  /// Public methods for testing auto-reconnect operations
  void startAutoReconnectForTesting(String deviceId) =>
      _startAutoReconnect(deviceId);
  void stopAutoReconnectForTesting(String deviceId) =>
      _stopAutoReconnect(deviceId);

  // Scan retry logic moved to ConnectionRetryManager

  void _ensureDeviceSignalState(String deviceId) {
    _deviceSignals.putIfAbsent(
      deviceId,
      () => DeviceSignalState(deviceId: deviceId),
    );
  }

  void _ensureDeviceSubscriptions(String deviceId) {
    final state = _deviceSignals[deviceId];
    if (state == null) return;

    // Avoid duplicate subscriptions
    state.eegSub ??= _channel.eegStreamFor(deviceId).listen((data) {
      state.eegCount++;
      _log.debug(
        '📊 EEG packet received for $deviceId (count: ${state.eegCount}): $data',
      );
      _signalsController.add(Map.from(_deviceSignals));
    });
    state.ppgSub ??= _channel.ppgStreamFor(deviceId).listen((data) {
      state.ppgCount++;
      _log.debug(
        '📊 PPG packet received for $deviceId (count: ${state.ppgCount})',
      );
      _signalsController.add(Map.from(_deviceSignals));
    });
    state.fnirSub ??= _channel.fnirStreamFor(deviceId).listen((data) {
      state.fnirCount++;
      _log.debug(
        '📊 fNIR packet received for $deviceId (count: ${state.fnirCount})',
      );
      _signalsController.add(Map.from(_deviceSignals));
    });

    // Quality measurement stream subscriptions
    print(
      '🔍 Setting up EEG Quality stream subscription for device: $deviceId',
    );
    state.eegQualitySub ??= _channel.eegQualityStreamFor(deviceId).listen((
      data,
    ) {
      state.eegQualityCount++;
      print(
        '📊 EEG Quality packet received for $deviceId (count: ${state.eegQualityCount})',
      );
      _log.debug(
        '📊 EEG Quality packet received for $deviceId (count: ${state.eegQualityCount})',
      );
      print('📊 EEG Quality data: $data');
      _log.debug('📊 EEG Quality data: $data');

      // Print detailed quality information
      final payload = data['payload'] as Map<String, dynamic>?;
      if (payload != null) {
        final channels = payload['channels'] as Map<String, dynamic>?;
        if (channels != null) {
          print('📊 Electrode Contact Quality:');
          _log.debug('📊 Electrode Contact Quality:');
          channels.forEach((channel, isGood) {
            final status = isGood ? '✅ GOOD' : '❌ POOR';
            print('📊   $channel: $status');
            _log.debug('📊   $channel: $status');
          });
        }
      }

      _signalsController.add(Map.from(_deviceSignals));
    });
    state.ppgQualitySub ??= _channel.ppgQualityStreamFor(deviceId).listen((
      data,
    ) {
      state.ppgQualityCount++;
      _signalsController.add(Map.from(_deviceSignals));
    });
    state.heartQualitySub ??= _channel.heartQualityStreamFor(deviceId).listen((
      data,
    ) {
      state.heartQualityCount++;
      _signalsController.add(Map.from(_deviceSignals));
    });
    state.artifactsSub ??= _channel.artifactsStreamFor(deviceId).listen((data) {
      state.artifactsCount++;
      _signalsController.add(Map.from(_deviceSignals));
    });

    // New EEG-derived data stream subscriptions
    state.hsiPrecisionSub ??= _channel.hsiPrecisionStreamFor(deviceId).listen((
      data,
    ) {
      state.hsiPrecisionCount++;
      _signalsController.add(Map.from(_deviceSignals));
    });
    state.bandPowersSub ??= _channel.bandPowersStreamFor(deviceId).listen((
      data,
    ) {
      state.bandPowersCount++;
      _signalsController.add(Map.from(_deviceSignals));
    });
    state.eegDerivedSub ??= _channel.eegDerivedStreamFor(deviceId).listen((
      data,
    ) {
      state.eegDerivedCount++;
      _signalsController.add(Map.from(_deviceSignals));
    });
    state.quantizationSub ??= _channel.quantizationStreamFor(deviceId).listen((
      data,
    ) {
      _log.info('Received quantization packet for $deviceId: $data');
      state.quantizationCount++;
      _signalsController.add(Map.from(_deviceSignals));
    });
  }

  void _teardownDeviceSubscriptions(DeviceSignalState? state) {
    if (state == null) return;

    state.eegSub?.cancel();
    state.ppgSub?.cancel();
    state.fnirSub?.cancel();
    state.eegSub = null;
    state.ppgSub = null;
    state.fnirSub = null;

    // Cancel quality measurement stream subscriptions
    state.eegQualitySub?.cancel();
    state.ppgQualitySub?.cancel();
    state.heartQualitySub?.cancel();
    state.artifactsSub?.cancel();
    state.eegQualitySub = null;
    state.ppgQualitySub = null;
    state.heartQualitySub = null;
    state.artifactsSub = null;

    // Cancel new EEG-derived data stream subscriptions
    state.hsiPrecisionSub?.cancel();
    state.bandPowersSub?.cancel();
    state.eegDerivedSub?.cancel();
    state.quantizationSub?.cancel();
    state.hsiPrecisionSub = null;
    state.bandPowersSub = null;
    state.eegDerivedSub = null;
    state.quantizationSub = null;
  }

  // === Private Signal Control Helpers ===
  /// Ensures data transmission is enabled for the specified device.
  ///
  /// This enables the device's data transmission capability (via enableDataTransmission),
  /// which is a prerequisite for receiving any signal data. However, individual signal
  /// types (EEG, PPG, fNIR) must still be started separately using their respective
  /// start methods (startEeg, startPpg, startFnir).
  ///
  /// Checks if data streaming is already active for the device. If not,
  /// attempts to start the data stream and updates the device state accordingly.
  /// Returns true if data transmission is confirmed to be active, false otherwise.
  Future<bool> _ensureTxOn(String deviceId) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return false;
    if (state.dataTxEnabled) return true;
    final ok = await _channel.startDataStream(deviceId);
    if (ok) {
      state.dataTxEnabled = true;
      _signalsController.add(Map.from(_deviceSignals));
    }
    return ok;
  }

  Future<void> _maybeTxOff(String deviceId) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return;
    if (!state.isEegActive &&
        !state.isPpgActive &&
        !state.isFnirActive &&
        state.dataTxEnabled) {
      final ok = await _channel.stopDataStream(deviceId);
      if (ok) {
        state.dataTxEnabled = false;
        _signalsController.add(Map.from(_deviceSignals));
      }
    }
  }

  /// Fetches device info to get accurate battery level and other details.
  void _fetchDeviceInfo(String deviceId) async {
    try {
      final deviceInfo = await _channel.getDeviceInfo(deviceId);
      if (deviceInfo != null && deviceInfo.batteryPercent != null) {
        final deviceIndex = _devices.indexWhere((d) => d.id == deviceId);
        if (deviceIndex != -1) {
          _devices[deviceIndex] = _devices[deviceIndex].copyWith(
            batteryLevel: deviceInfo.batteryPercent!.toInt(),
          );

          // Emit updated devices
          _devicesController.add(_devices);
          _log.info(
            'Updated device $deviceId battery level from device info: ${deviceInfo.batteryPercent}%',
          );
        }
      }
    } catch (e) {
      _log.error('Failed to fetch device info for $deviceId: $e');
    }
  }

  // === Simple EEG Recording Methods ===
  
  /// Start simple EEG recording to a CSV file
  Future<void> _startEegRecording(String deviceId) async {
    try {
      // Get app documents directory
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${deviceId}_eeg_$timestamp.csv';
      _eegFile = File('${directory.path}/$fileName');
      
      // Write CSV header
      await _eegFile!.writeAsString('timestamp,eeg1,eeg2,eeg3,eeg4\n');
      
      _log.info('Started EEG recording to: ${_eegFile!.path}');
      
      // Subscribe to EEG stream and write data
      _channel.eegStreamFor(deviceId).listen((data) {
        _writeEegData(data);
      });
      
    } catch (e) {
      _log.error('Failed to start EEG recording: $e');
    }
  }
  
  /// Write EEG data to file
  void _writeEegData(Map<String, dynamic> data) {
    if (_eegFile == null) return;
    
    try {
      final payload = data['payload'];
      if (payload != null && payload is Map) {
        final timestamp = payload['timestamp'];
        final channels = payload['channels'];
        if (channels != null && channels is Map) {
          final eeg1 = channels['EEG1'] ?? 0.0;
          final eeg2 = channels['EEG2'] ?? 0.0;
          final eeg3 = channels['EEG3'] ?? 0.0;
          final eeg4 = channels['EEG4'] ?? 0.0;
          
          // Write CSV line
          final csvLine = '$timestamp,$eeg1,$eeg2,$eeg3,$eeg4\n';
          _eegFile!.writeAsStringSync(csvLine, mode: FileMode.append);
        }
      }
    } catch (e) {
      _log.warn('Failed to write EEG data: $e');
    }
  }
  
  /// Stop EEG recording
  Future<void> _stopEegRecording() async {
    if (_eegFile != null) {
      _log.info('Stopped EEG recording. File saved to: ${_eegFile!.path}');
      _eegFile = null;
    }
  }
}
