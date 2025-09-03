/// Connection error handler for Muse EEG devices.
/// 
/// This service provides comprehensive error handling and recovery strategies for
/// connection issues with Muse EEG devices. It categorizes errors by type and
/// severity, tracks error history, and provides recommended recovery actions.
/// 
/// Features:
/// - Error categorization (network, device, permission, timeout, unknown)
/// - Severity classification (low, medium, high, critical)
/// - Recovery strategy recommendations
/// - Error history tracking and statistics
/// - Automatic vs manual recovery identification
import '../models/connection_state.dart';
import 'logging_service.dart';

/// Error categories for connection issues
enum ConnectionErrorCategory {
  network,      // Bluetooth/network connectivity issues
  device,       // Device-specific problems
  permission,   // Permission/authorization issues
  timeout,      // Connection timeouts
  unknown,      // Unclassified errors
}

/// Error severity levels
enum ErrorSeverity {
  low,      // Minor issues, automatic recovery possible
  medium,   // Moderate issues, user intervention may be needed
  high,     // Serious issues, requires user action
  critical, // Critical failures, may need app restart
}

/// Connection error information
class ConnectionError {
  final String deviceId;
  final ConnectionErrorCategory category;
  final ErrorSeverity severity;
  final String message;
  final String? details;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  const ConnectionError({
    required this.deviceId,
    required this.category,
    required this.severity,
    required this.message,
    this.details,
    required this.timestamp,
    this.metadata,
  });

  @override
  String toString() {
    return '${severity.name.toUpperCase()} ${category.name} error for $deviceId: $message';
  }
}

/// Recovery strategy for connection errors
class RecoveryStrategy {
  final String name;
  final String description;
  final List<String> actions;
  final Duration estimatedTime;
  final bool automatic;
  final bool requiresUserAction;

  const RecoveryStrategy({
    required this.name,
    required this.description,
    required this.actions,
    required this.estimatedTime,
    this.automatic = false,
    this.requiresUserAction = false,
  });
}

/// Manages connection errors and recovery strategies
class ConnectionErrorHandler {
  final LoggingService _log = LoggingService();
  final Map<String, List<ConnectionError>> _errorHistory = {};
  final Map<ConnectionErrorCategory, List<RecoveryStrategy>> _recoveryStrategies = {};

  ConnectionErrorHandler() {
    _initializeRecoveryStrategies();
  }

  /// Initialize default recovery strategies
  void _initializeRecoveryStrategies() {
    _recoveryStrategies[ConnectionErrorCategory.network] = [
      const RecoveryStrategy(
        name: 'Retry Connection',
        description: 'Attempt to reconnect after a short delay',
        actions: ['Wait 5 seconds', 'Retry connection'],
        estimatedTime: Duration(seconds: 10),
        automatic: true,
      ),
      const RecoveryStrategy(
        name: 'Check Bluetooth',
        description: 'Verify Bluetooth is enabled and working',
        actions: ['Check Bluetooth status', 'Toggle Bluetooth if needed'],
        estimatedTime: Duration(seconds: 30),
        requiresUserAction: true,
      ),
    ];

    _recoveryStrategies[ConnectionErrorCategory.device] = [
      const RecoveryStrategy(
        name: 'Device Reset',
        description: 'Reset device connection state',
        actions: ['Disconnect device', 'Wait 10 seconds', 'Reconnect'],
        estimatedTime: Duration(seconds: 15),
        automatic: true,
      ),
      const RecoveryStrategy(
        name: 'Device Power Cycle',
        description: 'Power cycle the Muse device',
        actions: ['Turn off device', 'Wait 5 seconds', 'Turn on device'],
        estimatedTime: Duration(seconds: 10),
        requiresUserAction: true,
      ),
    ];

    _recoveryStrategies[ConnectionErrorCategory.permission] = [
      const RecoveryStrategy(
        name: 'Request Permissions',
        description: 'Request necessary permissions from user',
        actions: ['Show permission dialog', 'Wait for user response'],
        estimatedTime: Duration(seconds: 5),
        requiresUserAction: true,
      ),
    ];

    _recoveryStrategies[ConnectionErrorCategory.timeout] = [
      const RecoveryStrategy(
        name: 'Extended Timeout',
        description: 'Increase connection timeout and retry',
        actions: ['Increase timeout to 60 seconds', 'Retry connection'],
        estimatedTime: Duration(seconds: 70),
        automatic: true,
      ),
    ];

    _recoveryStrategies[ConnectionErrorCategory.unknown] = [
      const RecoveryStrategy(
        name: 'General Recovery',
        description: 'Attempt general error recovery',
        actions: ['Reset connection state', 'Clear error history', 'Retry'],
        estimatedTime: Duration(seconds: 20),
        automatic: true,
      ),
    ];
  }

  /// Record a connection error
  void recordError(
    String deviceId,
    ConnectionErrorCategory category,
    String message, {
    ErrorSeverity severity = ErrorSeverity.medium,
    String? details,
    Map<String, dynamic>? metadata,
  }) {
    final error = ConnectionError(
      deviceId: deviceId,
      category: category,
      severity: severity,
      message: message,
      details: details,
      timestamp: DateTime.now(),
      metadata: metadata,
    );

    _errorHistory.putIfAbsent(deviceId, () => []).add(error);
    _log.error('Connection error recorded: $error');
  }

  /// Get error history for a device
  List<ConnectionError> getDeviceErrors(String deviceId) {
    return _errorHistory[deviceId] ?? [];
  }

  /// Get recent errors for a device
  List<ConnectionError> getRecentDeviceErrors(String deviceId, {int count = 5}) {
    final errors = getDeviceErrors(deviceId);
    if (errors.length <= count) return errors;
    return errors.sublist(errors.length - count);
  }

  /// Get errors by category
  List<ConnectionError> getErrorsByCategory(ConnectionErrorCategory category) {
    final allErrors = <ConnectionError>[];
    for (final deviceErrors in _errorHistory.values) {
      allErrors.addAll(deviceErrors.where((e) => e.category == category));
    }
    return allErrors;
  }

  /// Get errors by severity
  List<ConnectionError> getErrorsBySeverity(ErrorSeverity severity) {
    final allErrors = <ConnectionError>[];
    for (final deviceErrors in _errorHistory.values) {
      allErrors.addAll(deviceErrors.where((e) => e.severity == severity));
    }
    return allErrors;
  }

  /// Get recovery strategies for an error category
  List<RecoveryStrategy> getRecoveryStrategies(ConnectionErrorCategory category) {
    return _recoveryStrategies[category] ?? [];
  }

  /// Get recommended recovery strategy for a device
  RecoveryStrategy? getRecommendedRecovery(String deviceId) {
    final recentErrors = getRecentDeviceErrors(deviceId, count: 3);
    if (recentErrors.isEmpty) return null;

    // Find most common error category
    final categoryCounts = <ConnectionErrorCategory, int>{};
    for (final error in recentErrors) {
      categoryCounts[error.category] = (categoryCounts[error.category] ?? 0) + 1;
    }

    final mostCommonCategory = categoryCounts.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    final strategies = getRecoveryStrategies(mostCommonCategory);
    if (strategies.isEmpty) return null;

    // Prefer automatic strategies if available
    final automaticStrategies = strategies.where((s) => s.automatic).toList();
    if (automaticStrategies.isNotEmpty) {
      return automaticStrategies.first;
    }

    return strategies.first;
  }

  /// Check if device has recent critical errors
  bool hasCriticalErrors(String deviceId) {
    final recentErrors = getRecentDeviceErrors(deviceId, count: 5);
    return recentErrors.any((e) => e.severity == ErrorSeverity.critical);
  }

  /// Get error statistics for a device
  Map<String, dynamic> getDeviceErrorStats(String deviceId) {
    final errors = getDeviceErrors(deviceId);
    final categoryCounts = <String, int>{};
    final severityCounts = <String, int>{};

    for (final error in errors) {
      categoryCounts[error.category.name] = (categoryCounts[error.category.name] ?? 0) + 1;
      severityCounts[error.severity.name] = (severityCounts[error.severity.name] ?? 0) + 1;
    }

    return {
      'totalErrors': errors.length,
      'categoryBreakdown': categoryCounts,
      'severityBreakdown': severityCounts,
      'lastError': errors.isNotEmpty ? errors.last.timestamp.toIso8601String() : null,
      'hasCriticalErrors': hasCriticalErrors(deviceId),
    };
  }

  /// Clear error history for a device
  void clearDeviceErrors(String deviceId) {
    _errorHistory.remove(deviceId);
    _log.info('Cleared error history for device $deviceId');
  }

  /// Clear all error history
  void clearAllErrors() {
    _errorHistory.clear();
    _log.info('Cleared all error history');
  }

  /// Get summary of all errors
  Map<String, dynamic> getAllErrorSummary() {
    final summary = <String, dynamic>{};
    
    for (final deviceId in _errorHistory.keys) {
      summary[deviceId] = getDeviceErrorStats(deviceId);
    }
    
    return {
      'totalDevicesWithErrors': _errorHistory.length,
      'devices': summary,
    };
  }
}
