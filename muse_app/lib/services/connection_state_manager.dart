/// Connection state manager service
/// Handles state persistence, synchronization, and recovery
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/connection_state.dart';
import '../models/connection_state_machine.dart';
import '../models/muse_device.dart';
import 'logging_service.dart';
import 'connection_retry_manager.dart';
import 'connection_error_handler.dart';

/// Manages connection states for multiple devices with persistence
class ConnectionStateManager {
  static const String _prefsKey = 'muse_connection_states';
  static const String _deviceStatesKey = 'device_states';
  static const String _globalStateKey = 'global_state';
  
  final LoggingService _log = LoggingService();
  final Map<String, ConnectionStateMachine> _deviceStateMachines = {};
  ConnectionStateMachine? _globalStateMachine;
  
  // Add these fields at the top of the class
  final ConnectionRetryManager _retryManager = ConnectionRetryManager();
  final ConnectionErrorHandler _errorHandler = ConnectionErrorHandler();

  /// Get the retry manager
  ConnectionRetryManager get retryManager => _retryManager;

  /// Get the error handler
  ConnectionErrorHandler get errorHandler => _errorHandler;

  /// Get the state machine for a specific device
  ConnectionStateMachine getDeviceStateMachine(String deviceId) {
    return _deviceStateMachines.putIfAbsent(
      deviceId,
      () => ConnectionStateMachine(),
    );
  }
  
  /// Get the global state machine
  ConnectionStateMachine get globalStateMachine {
    return _globalStateMachine ??= ConnectionStateMachine();
  }
  
  /// Update device connection state
  Future<bool> updateDeviceState(
    String deviceId,
    ConnectionState newState, {
    String? reason,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final stateMachine = getDeviceStateMachine(deviceId);
      final success = stateMachine.transitionTo(newState, reason: reason, metadata: metadata);
      
      if (success) {
        _log.info('Device $deviceId state transition: ${stateMachine.lastTransition}');
        await _persistStates();
      } else {
        _log.warn('Invalid state transition for device $deviceId: ${stateMachine.currentState} -> $newState');
      }
      
      return success;
    } catch (e) {
      _log.error('Error updating device state: $e');
      return false;
    }
  }
  
  /// Force update device state (bypasses validation)
  Future<void> forceUpdateDeviceState(
    String deviceId,
    ConnectionState newState, {
    String? reason,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final stateMachine = getDeviceStateMachine(deviceId);
      stateMachine.forceTransitionTo(newState, reason: reason, metadata: metadata);
      
      _log.info('Forced device $deviceId state transition: ${stateMachine.lastTransition}');
      await _persistStates();
    } catch (e) {
      _log.error('Error forcing device state update: $e');
    }
  }
  
  /// Update global connection state
  Future<bool> updateGlobalState(
    ConnectionState newState, {
    String? reason,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final success = globalStateMachine.transitionTo(newState, reason: reason, metadata: metadata);
      
      if (success) {
        _log.info('Global state transition: ${globalStateMachine.lastTransition}');
        await _persistStates();
      } else {
        _log.warn('Invalid global state transition: ${globalStateMachine.currentState} -> $newState');
      }
      
      return success;
    } catch (e) {
      _log.error('Error updating global state: $e');
      return false;
    }
  }
  
  /// Get all device states
  Map<String, ConnectionState> getAllDeviceStates() {
    return Map.fromEntries(
      _deviceStateMachines.entries.map(
        (entry) => MapEntry(entry.key, entry.value.currentState),
      ),
    );
  }
  
  /// Get devices in a specific state
  List<String> getDevicesInState(ConnectionState state) {
    return _deviceStateMachines.entries
        .where((entry) => entry.value.currentState == state)
        .map((entry) => entry.key)
        .toList();
  }
  
  /// Get connected devices
  List<String> getConnectedDevices() {
    return getDevicesInState(ConnectionState.connected);
  }
  
  /// Get devices attempting to connect
  List<String> getConnectingDevices() {
    return getDevicesInState(ConnectionState.connecting);
  }
  
  /// Check if any device is connected
  bool get hasConnectedDevices => getConnectedDevices().isNotEmpty;
  
  /// Check if any device is connecting
  bool get hasConnectingDevices => getConnectingDevices().isNotEmpty;
  
  /// Get connection statistics for a device
  Map<String, dynamic> getDeviceStats(String deviceId) {
    final stateMachine = getDeviceStateMachine(deviceId);
    return stateMachine.getConnectionStats();
  }
  
  /// Get global connection statistics
  Map<String, dynamic> getGlobalStats() {
    return globalStateMachine.getConnectionStats();
  }
  
  /// Validate all state machines
  bool validateAllStates() {
    bool allValid = globalStateMachine.validateState();
    
    for (final entry in _deviceStateMachines.entries) {
      if (!entry.value.validateState()) {
        _log.warn('Invalid state detected for device ${entry.key}');
        allValid = false;
      }
    }
    
    return allValid;
  }
  
  /// Recover from inconsistent states
  Future<void> recoverStates() async {
    _log.info('Starting state recovery...');
    
    // Validate all states
    if (!validateAllStates()) {
      _log.warn('Invalid states detected, attempting recovery');
      
      // Reset global state if invalid
      if (!globalStateMachine.validateState()) {
        globalStateMachine.reset();
        _log.info('Reset global state machine');
      }
      
      // Reset invalid device states
      for (final entry in _deviceStateMachines.entries) {
        if (!entry.value.validateState()) {
          entry.value.reset();
          _log.info('Reset state machine for device ${entry.key}');
        }
      }
      
      await _persistStates();
    }
  }
  
  /// Clear all states (for testing or reset)
  Future<void> clearAllStates() async {
    _deviceStateMachines.clear();
    _globalStateMachine?.reset();
    await _persistStates();
    _log.info('Cleared all connection states');
  }
  
  /// Persist states to SharedPreferences
  Future<void> _persistStates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Persist device states
      final deviceStates = Map.fromEntries(
        _deviceStateMachines.entries.map(
          (entry) => MapEntry(entry.key, entry.value.toMap()),
        ),
      );
      
      await prefs.setString('${_prefsKey}_$_deviceStatesKey', jsonEncode(deviceStates));
      
      // Persist global state
      if (_globalStateMachine != null) {
        await prefs.setString('${_prefsKey}_$_globalStateKey', jsonEncode(_globalStateMachine!.toMap()));
      }
      
      _log.debug('Persisted connection states');
    } catch (e) {
      _log.error('Error persisting connection states: $e');
    }
  }
  
  /// Load states from SharedPreferences
  Future<void> loadStates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load device states
      final deviceStatesJson = prefs.getString('${_prefsKey}_$_deviceStatesKey');
      if (deviceStatesJson != null) {
        final deviceStates = Map<String, dynamic>.from(jsonDecode(deviceStatesJson));
        
        for (final entry in deviceStates.entries) {
          final stateMachine = ConnectionStateMachine();
          stateMachine.fromMap(entry.value);
          _deviceStateMachines[entry.key] = stateMachine;
        }
      }
      
      // Load global state
      final globalStateJson = prefs.getString('${_prefsKey}_$_globalStateKey');
      if (globalStateJson != null) {
        _globalStateMachine = ConnectionStateMachine();
        _globalStateMachine!.fromMap(jsonDecode(globalStateJson));
      }
      
      _log.info('Loaded connection states: ${_deviceStateMachines.length} devices');
    } catch (e) {
      _log.error('Error loading connection states: $e');
      // Reset to safe state if loading fails
      await clearAllStates();
    }
  }
  
  /// Initialize the connection state manager
  Future<void> initialize() async {
    await loadStates();
    await recoverStates();
    _log.info('Connection state manager initialized');
  }

  /// Attempt connection with retry logic
  Future<bool> attemptConnection(
    String deviceId, {
    String? reason,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Check if we can retry
      if (!_retryManager.canRetry(deviceId)) {
        _log.warn('Cannot retry connection for device $deviceId - max attempts or delay not met');
        return false;
      }

      // Record retry attempt
      _retryManager.recordRetryAttempt(
        deviceId,
        ConnectionState.connecting,
        reason: reason,
        metadata: metadata,
      );

      // Update state to connecting
      final success = await updateDeviceState(
        deviceId,
        ConnectionState.connecting,
        reason: reason,
        metadata: metadata,
      );

      if (success) {
        _log.info('Connection attempt initiated for device $deviceId');
      } else {
        _log.warn('Failed to update state for connection attempt on device $deviceId');
      }

      return success;
    } catch (e) {
      _log.error('Error during connection attempt: $e');
      return false;
    }
  }

  /// Handle connection failure with error categorization
  Future<void> handleConnectionFailure(
    String deviceId,
    String errorMessage, {
    ConnectionErrorCategory category = ConnectionErrorCategory.unknown,
    ErrorSeverity severity = ErrorSeverity.medium,
    String? details,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Record the error
      _errorHandler.recordError(
        deviceId,
        category,
        errorMessage,
        severity: severity,
        details: details,
        metadata: metadata,
      );

      // Update state to failed
      await forceUpdateDeviceState(
        deviceId,
        ConnectionState.failed,
        reason: 'Connection failed: $errorMessage',
        metadata: metadata,
      );

      // Get recommended recovery strategy
      final recovery = _errorHandler.getRecommendedRecovery(deviceId);
      if (recovery != null) {
        _log.info('Recommended recovery for device $deviceId: ${recovery.name}');
        
        if (recovery.automatic) {
          _log.info('Attempting automatic recovery: ${recovery.description}');
          // TODO: Implement automatic recovery logic
        } else {
          _log.info('Manual recovery required: ${recovery.description}');
          // TODO: Notify UI for user action
        }
      }

      _log.info('Connection failure handled for device $deviceId');
    } catch (e) {
      _log.error('Error handling connection failure: $e');
    }
  }

  /// Get comprehensive connection status for a device
  Map<String, dynamic> getDeviceConnectionStatus(String deviceId) {
    final stateMachine = getDeviceStateMachine(deviceId);
    final retryStats = _retryManager.getRetryStats(deviceId);
    final errorStats = _errorHandler.getDeviceErrorStats(deviceId);
    final recovery = _errorHandler.getRecommendedRecovery(deviceId);

    return {
      'deviceId': deviceId,
      'currentState': stateMachine.currentState.name,
      'stateDuration': stateMachine.getCurrentStateDuration()?.inSeconds,
      'retryStats': retryStats,
      'errorStats': errorStats,
      'recommendedRecovery': recovery?.name,
      'canRetry': _retryManager.canRetry(deviceId),
      'hasCriticalErrors': _errorHandler.hasCriticalErrors(deviceId),
      'lastError': errorStats['lastError'],
    };
  }

  /// Get comprehensive status for all devices
  Map<String, dynamic> getAllDevicesStatus() {
    final status = <String, dynamic>{};
    
    for (final deviceId in _deviceStateMachines.keys) {
      status[deviceId] = getDeviceConnectionStatus(deviceId);
    }
    
    return {
      'totalDevices': _deviceStateMachines.length,
      'devices': status,
      'globalState': globalStateMachine.currentState.name,
      'hasPendingRetries': _retryManager.hasPendingRetries,
      'totalDevicesWithErrors': _errorHandler.getAllErrorSummary()['totalDevicesWithErrors'],
    };
  }
}
