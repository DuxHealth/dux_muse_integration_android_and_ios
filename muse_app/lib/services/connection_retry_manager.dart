/// Connection retry manager for Muse EEG devices
/// Implements exponential backoff and smart retry strategies
import 'dart:async';
import 'dart:math';
import '../models/connection_state.dart';
import 'logging_service.dart';

/// Represents a connection retry attempt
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

  const RetryConfig({
    this.maxAttempts = 3,
    this.initialDelay = const Duration(seconds: 2),
    this.backoffMultiplier = 2.0,
    this.maxDelay = const Duration(minutes: 5),
    this.timeout = const Duration(seconds: 30),
  });
}

/// Manages connection retry logic with exponential backoff
class ConnectionRetryManager {
  static const String _prefsKey = 'connection_retry_data';
  
  final LoggingService _log = LoggingService();
  final Map<String, List<ConnectionRetryAttempt>> _retryHistory = {};
  final Map<String, Timer> _activeRetries = {};
  final Map<String, RetryConfig> _deviceConfigs = {};
  
  /// Default retry configuration
  static const RetryConfig defaultConfig = RetryConfig();

  /// Get retry configuration for a device
  RetryConfig getRetryConfig(String deviceId) {
    return _deviceConfigs[deviceId] ?? defaultConfig;
  }

  /// Set custom retry configuration for a device
  void setRetryConfig(String deviceId, RetryConfig config) {
    _deviceConfigs[deviceId] = config;
    _log.info('Set retry config for $deviceId: ${config.maxAttempts} attempts, ${config.initialDelay} initial delay');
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
}
