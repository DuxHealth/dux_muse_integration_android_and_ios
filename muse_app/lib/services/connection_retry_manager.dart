/// Connection retry manager for Muse EEG devices.
/// 
/// This service implements intelligent retry logic for connection failures with
/// exponential backoff, configurable retry policies, and automatic reconnection
/// capabilities. It provides comprehensive retry statistics and handles the
/// Muse SDK's specific reconnection requirements.
/// 
/// Features:
/// - Exponential backoff with configurable parameters
/// - Automatic reconnection on connection failures
/// - Per-device retry configuration and statistics
/// - Muse SDK race condition handling
/// - Retry attempt tracking and reporting
import 'dart:async';
import 'dart:math';
import '../models/connection_state.dart';
import 'logging_service.dart';
import 'package:muse_app/models/muse_error_event.dart';
import 'package:muse_app/models/muse_status.dart';

/// Represents a connection retry attempt.
/// 
/// This class encapsulates information about a single retry attempt, including
/// timing, target state, and optional metadata for debugging and statistics.
class ConnectionRetryAttempt {
  final String deviceId;
  final int attemptNumber;
  final DateTime timestamp;
  final ConnectionState targetState;
  final String? reason;
  final Map<String, dynamic>? metadata;

  const ConnectionRetryAttempt({
    required this.deviceId,
    required this.attemptNumber,
    required this.timestamp,
    required this.targetState,
    this.reason,
    this.metadata,
  });

  @override
  String toString() {
    return 'Retry $attemptNumber for $deviceId -> ${targetState.name} at ${timestamp.toIso8601String()}';
  }
}

/// Connection retry configuration
class RetryConfig {
  final int maxAttempts;
  final Duration initialDelay;
  final double backoffMultiplier;
  final Duration maxDelay;
  final Duration timeout;
  final Duration reconnectDelay; // Delay before reconnecting to avoid Muse SDK race condition

  const RetryConfig({
    this.maxAttempts = 3,
    this.initialDelay = const Duration(seconds: 2),
    this.backoffMultiplier = 2.0,
    this.maxDelay = const Duration(minutes: 5),
    this.timeout = const Duration(seconds: 30),
    this.reconnectDelay = const Duration(seconds: 1), // Muse SDK recommended delay
  });
}

/// Manages connection retry logic with exponential backoff
class ConnectionRetryManager {
  // static const String _prefsKey = 'connection_retry_data'; // reserved for future persistence
  
  final LoggingService _log = LoggingService();
  final Map<String, List<ConnectionRetryAttempt>> _retryHistory = {};
  final Map<String, Timer> _activeRetries = {};
  final Map<String, RetryConfig> _deviceConfigs = {};
  final Set<String> _autoReconnectDevices = {};
  final StreamController<ConnectionRetryAttempt> _attemptsController = StreamController<ConnectionRetryAttempt>.broadcast();
  StreamSubscription<MuseErrorEvent>? _errorSubscription;
  StreamSubscription<MuseStatus>? _statusSubscription;
  Future<bool> Function(String deviceId)? _reconnect;
  
  // Scan retry management
  int _scanRetryCount = 0;
  static const int _maxScanRetries = 3;
  Timer? _scanRetryTimer;
  
  /// Default retry configuration
  static const RetryConfig defaultConfig = RetryConfig();

  /// Stream of retry attempts for UI consumption
  Stream<ConnectionRetryAttempt> get attemptsStream => _attemptsController.stream;

  /// Attach typed streams and reconnect callback for auto-reconnect orchestration
  void attachStreams({
    required Stream<MuseErrorEvent> errorStream,
    required Stream<MuseStatus> connectionStatusStream,
    required Future<bool> Function(String deviceId) reconnect,
  }) {
    _errorSubscription?.cancel();
    _statusSubscription?.cancel();
    _reconnect = reconnect;

    _errorSubscription = errorStream.listen(_handleErrorEvent, onError: (_) {});
    _statusSubscription = connectionStatusStream.listen(_handleConnectionStatus, onError: (_) {});
    _log.debug('Auto-reconnect streams initialized');
  }

  /// Get retry configuration for a device
  RetryConfig getRetryConfig(String deviceId) {
    return _deviceConfigs[deviceId] ?? defaultConfig;
  }

  /// Set custom retry configuration for a device
  void setRetryConfig(String deviceId, RetryConfig config) {
    _deviceConfigs[deviceId] = config;
    _log.info('Set retry config for $deviceId: ${config.maxAttempts} attempts, ${config.initialDelay} initial delay');
  }

  /// Begin auto-reconnect management for a device
  void startAutoReconnect(String deviceId, {RetryConfig? config}) {
    if (config != null) {
      setRetryConfig(deviceId, config);
    }
    _autoReconnectDevices.add(deviceId);
    _log.info('Started auto-reconnect for device $deviceId: ${getRetryConfig(deviceId).maxAttempts} attempts, ${getRetryConfig(deviceId).initialDelay} base delay');
  }

  /// Stop auto-reconnect for a device and clear timers/history
  void stopAutoReconnect(String deviceId) {
    _autoReconnectDevices.remove(deviceId);
    _activeRetries[deviceId]?.cancel();
    _activeRetries.remove(deviceId);
    _log.info('Stopped auto-reconnect for device $deviceId');
  }

  /// Stop all auto-reconnect sessions
  void stopAllAutoReconnect() {
    final devices = List<String>.from(_autoReconnectDevices);
    for (final id in devices) {
      stopAutoReconnect(id);
    }
    _log.info('Stopped all auto-reconnect sessions');
  }

  /// Schedule a scan retry with exponential backoff
  void scheduleScanRetry(Future<void> Function() scanFunction) {
    if (_scanRetryCount >= _maxScanRetries) {
      _log.error('Scan failed after $_maxScanRetries attempts. Please try manually.');
      return;
    }

    _scanRetryCount++;
    _log.info('Scheduling scan retry ${_scanRetryCount}/$_maxScanRetries');

    // Exponential backoff: 1s, 2s, 4s
    final delay = Duration(seconds: 1 << (_scanRetryCount - 1));
    
    _scanRetryTimer?.cancel();
    _scanRetryTimer = Timer(delay, () async {
      try {
        await scanFunction();
        resetScanRetryCount();
        _log.info('Scan retry successful');
      } catch (e) {
        _log.error('Scan retry failed: $e');
        scheduleScanRetry(scanFunction);
      }
    });
  }

  /// Reset scan retry count
  void resetScanRetryCount() {
    _scanRetryCount = 0;
    _scanRetryTimer?.cancel();
    _scanRetryTimer = null;
  }

  /// Get scan retry status information
  Map<String, dynamic> getScanRetryStatus() {
    return {
      'isRetrying': _scanRetryCount > 0,
      'currentAttempt': _scanRetryCount,
      'maxAttempts': _maxScanRetries,
      'remainingAttempts': _maxScanRetries - _scanRetryCount,
      'status': _scanRetryCount > 0 ? 'Retrying scan... (${_scanRetryCount}/$_maxScanRetries)' : 'Ready to scan',
    };
  }

  /// Check if device can attempt retry
  bool canRetry(String deviceId) {
    final config = getRetryConfig(deviceId);
    final attempts = _getRetryAttempts(deviceId);
    
    // Check if we haven't exceeded max attempts
    if (attempts.length >= config.maxAttempts) {
      _log.warn('Device $deviceId has exceeded max retry attempts (${config.maxAttempts})');
      return false;
    }
    
    // Check if enough time has passed since last attempt
    if (attempts.isNotEmpty) {
      final lastAttempt = attempts.last;
      final timeSinceLastAttempt = DateTime.now().difference(lastAttempt.timestamp);
      final requiredDelay = _calculateDelay(attempts.length, config);
      
      if (timeSinceLastAttempt < requiredDelay) {
        _log.debug('Device $deviceId retry delay not met: ${timeSinceLastAttempt.inSeconds}s < ${requiredDelay.inSeconds}s');
        return false;
      }
    }
    
    return true;
  }

  /// Calculate delay for next retry attempt
  Duration _calculateDelay(int attemptNumber, RetryConfig config) {
    final delay = config.initialDelay * pow(config.backoffMultiplier, attemptNumber - 1);
    return delay > config.maxDelay ? config.maxDelay : delay;
  }

  /// Get retry attempts for a device
  List<ConnectionRetryAttempt> _getRetryAttempts(String deviceId) {
    return _retryHistory[deviceId] ?? [];
  }

  /// Record a retry attempt
  void recordRetryAttempt(
    String deviceId,
    ConnectionState targetState, {
    String? reason,
    Map<String, dynamic>? metadata,
  }) {
    final attempts = _getRetryAttempts(deviceId);
    final attemptNumber = attempts.length + 1;
    
    final attempt = ConnectionRetryAttempt(
      deviceId: deviceId,
      attemptNumber: attemptNumber,
      timestamp: DateTime.now(),
      targetState: targetState,
      reason: reason,
      metadata: metadata,
    );
    
    _retryHistory.putIfAbsent(deviceId, () => []).add(attempt);
    _log.info('Recorded retry attempt $attemptNumber for $deviceId: $attempt');
    // Notify listeners (e.g., UI) about the new attempt
    try {
      _attemptsController.add(attempt);
    } catch (_) {}
  }

  /// Get retry statistics for a device
  Map<String, dynamic> getRetryStats(String deviceId) {
    final attempts = _getRetryAttempts(deviceId);
    final config = getRetryConfig(deviceId);
    
    if (attempts.isEmpty) {
      return {
        'totalAttempts': 0,
        'remainingAttempts': config.maxAttempts,
        'lastAttempt': null,
        'nextRetryAvailable': true,
        'estimatedNextRetry': null,
      };
    }
    
    final lastAttempt = attempts.last;
    final timeSinceLastAttempt = DateTime.now().difference(lastAttempt.timestamp);
    final requiredDelay = _calculateDelay(attempts.length, config);
    final nextRetryAvailable = timeSinceLastAttempt >= requiredDelay;
    final estimatedNextRetry = nextRetryAvailable ? null : 
        lastAttempt.timestamp.add(requiredDelay);
    
    return {
      'totalAttempts': attempts.length,
      'remainingAttempts': config.maxAttempts - attempts.length,
      'lastAttempt': lastAttempt.timestamp.toIso8601String(),
      'nextRetryAvailable': nextRetryAvailable,
      'estimatedNextRetry': estimatedNextRetry?.toIso8601String(),
      'timeSinceLastAttempt': timeSinceLastAttempt.inSeconds,
      'requiredDelay': requiredDelay.inSeconds,
    };
  }

  /// Reset retry attempts for a device
  void resetRetries(String deviceId) {
    _retryHistory.remove(deviceId);
    _activeRetries[deviceId]?.cancel();
    _activeRetries.remove(deviceId);
    _log.info('Reset retry attempts for device $deviceId');
  }

  /// Clear all retry data
  void clearAllRetries() {
    _retryHistory.clear();
    for (final timer in _activeRetries.values) {
      timer.cancel();
    }
    _activeRetries.clear();
    _log.info('Cleared all retry data');
  }

  /// Get devices with active retry attempts
  List<String> getDevicesWithRetries() {
    return _retryHistory.keys.toList();
  }

  /// Check if any device has pending retries
  bool get hasPendingRetries => _retryHistory.isNotEmpty;

  /// Get summary of all retry attempts
  Map<String, dynamic> getAllRetrySummary() {
    final summary = <String, dynamic>{};
    
    for (final deviceId in _retryHistory.keys) {
      summary[deviceId] = getRetryStats(deviceId);
    }
    
    return {
      'totalDevicesWithRetries': _retryHistory.length,
      'devices': summary,
    };
  }

  void _handleErrorEvent(MuseErrorEvent event) {
    final deviceId = event.deviceId;
    if (deviceId == null || !_autoReconnectDevices.contains(deviceId)) {
      return;
    }
    if (event.code != 'CONNECT_TIMEOUT' && event.code != 'CONNECT_FAILURE') {
      return;
    }
    if (!canRetry(deviceId)) {
      return;
    }
    _scheduleRetry(deviceId);
    _log.info('Auto-reconnect triggered for device $deviceId due to ${event.code}');
  }

  void _handleConnectionStatus(MuseStatus status) {
    final String? deviceId = status.deviceId;
    if (!_autoReconnectDevices.contains(deviceId)) {
      return;
    }
    if (status.connectionState == MuseConnectionState.connected && deviceId != null) {
      stopAutoReconnect(deviceId);
      resetRetries(deviceId);
      _log.info('Auto-reconnect cancelled for device $deviceId: connection successful');
    }
  }

  void _scheduleRetry(String deviceId) {
    final config = getRetryConfig(deviceId);
    final attempts = _getRetryAttempts(deviceId);
    final nextAttemptNumber = attempts.length + 1;
    final delay = _calculateDelay(nextAttemptNumber, config);

    _activeRetries[deviceId]?.cancel();
    _activeRetries[deviceId] = Timer(delay, () async {
      if (!_autoReconnectDevices.contains(deviceId)) {
        return;
      }
      if (_reconnect == null) {
        return;
      }
      
      // Add the 1-second delay before reconnecting to avoid race condition
      // This addresses the Muse SDK race condition mentioned in the documentation
      _log.info('Waiting ${config.reconnectDelay.inSeconds}s before reconnecting to avoid SDK race condition');
      await Future.delayed(config.reconnectDelay);
      
      _log.info('Auto-reconnect attempt initiated for device $deviceId');
      try {
        await _reconnect!(deviceId);
      } finally {
        // Record the attempt regardless of result; next scheduling is event-driven
        recordRetryAttempt(deviceId, ConnectionState.connecting, reason: 'auto-reconnect');
      }
    });
  }

  /// Dispose stream subscriptions and timers
  void dispose() {
    stopAllAutoReconnect();
    _errorSubscription?.cancel();
    _statusSubscription?.cancel();
    _errorSubscription = null;
    _statusSubscription = null;
    _scanRetryTimer?.cancel();
    _scanRetryTimer = null;
    _reconnect = null;
    _log.info('ConnectionRetryManager disposed');
    try {
      _attemptsController.close();
    } catch (_) {}
  }
}
