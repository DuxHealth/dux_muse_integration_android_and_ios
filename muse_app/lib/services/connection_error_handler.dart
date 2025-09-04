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

  /// Handle a general error message with classification and recovery suggestions
  /// 
  /// [errorMessage] The error message to process
  /// [deviceId] Optional device ID if the error is device-specific
  /// [isRecoverable] Whether the error is recoverable
  /// [metadata] Additional error metadata
  /// 
  /// Returns a processed error with user-friendly message and recovery suggestions
  ProcessedError handleError({
    required String errorMessage,
    String? deviceId,
    bool isRecoverable = true,
    Map<String, dynamic>? metadata,
  }) {
    final error = _classifyError(errorMessage, deviceId, metadata);
    final userMessage = _generateUserFriendlyMessage(error);
    final recoverySuggestions = _getRecoverySuggestions(error);
    
    // Record the error if device ID is provided
    if (deviceId != null) {
      recordError(
        deviceId,
        error.category,
        error.message,
        severity: error.severity,
        details: error.details,
        metadata: error.metadata,
      );
    }
    
    return ProcessedError(
      originalMessage: errorMessage,
      userFriendlyMessage: userMessage,
      recoverySuggestions: recoverySuggestions,
      isRecoverable: isRecoverable,
      category: error.category,
      severity: error.severity,
      deviceId: deviceId,
    );
  }

  /// Handle a typed error event from the platform
  /// 
  /// [errorEvent] The typed error event to process
  /// 
  /// Returns a processed error with user-friendly message and recovery suggestions
  ProcessedError handleTypedError(dynamic errorEvent) {
    final deviceId = errorEvent.deviceId;
    final code = errorEvent.code;
    final message = errorEvent.message;
    
    final error = _classifyTypedError(code, message, deviceId);
    final userMessage = _generateUserFriendlyMessage(error);
    final recoverySuggestions = _getRecoverySuggestions(error);
    
    // Record the error if device ID is provided
    if (deviceId != null) {
      recordError(
        deviceId,
        error.category,
        error.message,
        severity: error.severity,
        details: error.details,
        metadata: error.metadata,
      );
    }
    
    return ProcessedError(
      originalMessage: message,
      userFriendlyMessage: userMessage,
      recoverySuggestions: recoverySuggestions,
      isRecoverable: _isRecoverableError(error),
      category: error.category,
      severity: error.severity,
      deviceId: deviceId,
    );
  }

  /// Handle an operation error from platform events
  /// 
  /// [eventData] The operation error event data
  /// 
  /// Returns a processed error with user-friendly message and recovery suggestions
  ProcessedError handleOperationError(Map<String, dynamic> eventData) {
    final error = eventData['error'] as String? ?? 'Unknown error';
    final details = eventData['details'] as String?;
    final code = (eventData['code'] as String?)?.toUpperCase();
    final deviceId = eventData['deviceId'] as String?;
    
    final classifiedError = _classifyOperationError(error, code, details, deviceId);
    final userMessage = _generateUserFriendlyMessage(classifiedError);
    final recoverySuggestions = _getRecoverySuggestions(classifiedError);
    
    // Record the error if device ID is provided
    if (deviceId != null) {
      recordError(
        deviceId,
        classifiedError.category,
        classifiedError.message,
        severity: classifiedError.severity,
        details: classifiedError.details,
        metadata: classifiedError.metadata,
      );
    }
    
    return ProcessedError(
      originalMessage: error,
      userFriendlyMessage: userMessage,
      recoverySuggestions: recoverySuggestions,
      isRecoverable: _isRecoverableError(classifiedError),
      category: classifiedError.category,
      severity: classifiedError.severity,
      deviceId: deviceId,
    );
  }

  /// Classify a general error message
  ConnectionError _classifyError(String message, String? deviceId, Map<String, dynamic>? metadata) {
    final lowerMessage = message.toLowerCase();
    
    ConnectionErrorCategory category = ConnectionErrorCategory.unknown;
    ErrorSeverity severity = ErrorSeverity.medium;
    
    // Classify by message content
    if (lowerMessage.contains('bluetooth') || lowerMessage.contains('connection') || lowerMessage.contains('network')) {
      category = ConnectionErrorCategory.network;
      severity = ErrorSeverity.high;
    } else if (lowerMessage.contains('device') || lowerMessage.contains('not found') || lowerMessage.contains('unavailable')) {
      category = ConnectionErrorCategory.device;
      severity = ErrorSeverity.high;
    } else if (lowerMessage.contains('permission') || lowerMessage.contains('access') || lowerMessage.contains('denied')) {
      category = ConnectionErrorCategory.permission;
      severity = ErrorSeverity.critical;
    } else if (lowerMessage.contains('timeout') || lowerMessage.contains('timed out')) {
      category = ConnectionErrorCategory.timeout;
      severity = ErrorSeverity.medium;
    } else if (lowerMessage.contains('scan') || lowerMessage.contains('discovery')) {
      category = ConnectionErrorCategory.network;
      severity = ErrorSeverity.medium;
    }
    
    return ConnectionError(
      deviceId: deviceId ?? 'unknown',
      category: category,
      severity: severity,
      message: message,
      details: null,
      timestamp: DateTime.now(),
      metadata: metadata,
    );
  }

  /// Classify a typed error from platform
  ConnectionError _classifyTypedError(String code, String message, String? deviceId) {
    ConnectionErrorCategory category = ConnectionErrorCategory.unknown;
    ErrorSeverity severity = ErrorSeverity.medium;
    
    switch (code.toUpperCase()) {
      case 'CONNECT_FAILURE':
      case 'CONNECT_TIMEOUT':
        category = ConnectionErrorCategory.network;
        severity = ErrorSeverity.high;
        break;
      case 'DEVICE_NOT_FOUND':
      case 'DEVICE_UNAVAILABLE':
        category = ConnectionErrorCategory.device;
        severity = ErrorSeverity.high;
        break;
      case 'PERMISSION_DENIED':
      case 'ACCESS_DENIED':
        category = ConnectionErrorCategory.permission;
        severity = ErrorSeverity.critical;
        break;
      case 'SCAN_FAILED':
      case 'DISCOVERY_FAILED':
        category = ConnectionErrorCategory.network;
        severity = ErrorSeverity.medium;
        break;
      default:
        category = ConnectionErrorCategory.unknown;
        severity = ErrorSeverity.medium;
    }
    
    return ConnectionError(
      deviceId: deviceId ?? 'unknown',
      category: category,
      severity: severity,
      message: message,
      details: null,
      timestamp: DateTime.now(),
      metadata: {'code': code},
    );
  }

  /// Classify an operation error
  ConnectionError _classifyOperationError(String error, String? code, String? details, String? deviceId) {
    final lowerError = error.toLowerCase();
    
    ConnectionErrorCategory category = ConnectionErrorCategory.unknown;
    ErrorSeverity severity = ErrorSeverity.medium;
    
    // Classify by error content and code
    if (code == 'CONNECT_FAILURE' || code == 'DEVICE_NOT_FOUND') {
      category = ConnectionErrorCategory.device;
      severity = ErrorSeverity.high;
    } else if (lowerError.contains('scan')) {
      category = ConnectionErrorCategory.network;
      severity = ErrorSeverity.medium;
    } else if (lowerError.contains('connection')) {
      category = ConnectionErrorCategory.network;
      severity = ErrorSeverity.high;
    } else if (lowerError.contains('permission')) {
      category = ConnectionErrorCategory.permission;
      severity = ErrorSeverity.critical;
    }
    
    return ConnectionError(
      deviceId: deviceId ?? 'unknown',
      category: category,
      severity: severity,
      message: error,
      details: details,
      timestamp: DateTime.now(),
      metadata: {'code': code},
    );
  }

  /// Generate user-friendly error message
  String _generateUserFriendlyMessage(ConnectionError error) {
    String userMessage = error.message;
    
    // Provide friendlier messages for common errors
    switch (error.category) {
      case ConnectionErrorCategory.device:
        if (error.message.toLowerCase().contains('not found') || 
            error.message.toLowerCase().contains('unavailable')) {
          userMessage = 'Device not found. Please make sure your device is on and in pairing mode';
        }
        break;
      case ConnectionErrorCategory.network:
        if (error.message.toLowerCase().contains('connection')) {
          userMessage = 'Connection failed. Please check if the device is nearby and try again';
        } else if (error.message.toLowerCase().contains('scan')) {
          userMessage = 'Device scan failed. Please try stopping and restarting the scan';
        }
        break;
      case ConnectionErrorCategory.permission:
        userMessage = 'Permission denied. Please grant the required permissions in device settings';
        break;
      case ConnectionErrorCategory.timeout:
        userMessage = 'Connection timed out. Please try again';
        break;
      default:
        userMessage = error.message;
    }
    
    // Add details if available
    if (error.details != null) {
      userMessage += '\n\nDetails: ${error.details}';
    }
    
    return userMessage;
  }

  /// Get recovery suggestions for an error
  List<String> _getRecoverySuggestions(ConnectionError error) {
    final suggestions = <String>[];
    
    switch (error.category) {
      case ConnectionErrorCategory.network:
        if (error.message.toLowerCase().contains('scan')) {
          suggestions.add('Try stopping and restarting the scan');
        } else if (error.message.toLowerCase().contains('connection')) {
          suggestions.add('Check if the device is still nearby and try reconnecting');
        }
        break;
      case ConnectionErrorCategory.device:
        suggestions.add('Make sure the device is powered on and in pairing mode');
        suggestions.add('Try moving closer to the device');
        break;
      case ConnectionErrorCategory.permission:
        suggestions.add('Grant the required permissions in device settings');
        break;
      case ConnectionErrorCategory.timeout:
        suggestions.add('Try again in a few moments');
        break;
      default:
        suggestions.add('Please try again');
    }
    
    return suggestions;
  }

  /// Check if an error is recoverable
  bool _isRecoverableError(ConnectionError error) {
    switch (error.severity) {
      case ErrorSeverity.low:
      case ErrorSeverity.medium:
        return true;
      case ErrorSeverity.high:
        return error.category != ConnectionErrorCategory.permission;
      case ErrorSeverity.critical:
        return false;
    }
  }
}

/// Processed error with user-friendly message and recovery suggestions
class ProcessedError {
  final String originalMessage;
  final String userFriendlyMessage;
  final List<String> recoverySuggestions;
  final bool isRecoverable;
  final ConnectionErrorCategory category;
  final ErrorSeverity severity;
  final String? deviceId;

  const ProcessedError({
    required this.originalMessage,
    required this.userFriendlyMessage,
    required this.recoverySuggestions,
    required this.isRecoverable,
    required this.category,
    required this.severity,
    this.deviceId,
  });

  /// Get formatted recovery suggestions as a single string
  String get formattedRecoverySuggestions {
    if (recoverySuggestions.isEmpty) return '';
    return '\n\nSuggestions:\n${recoverySuggestions.map((s) => '• $s').join('\n')}';
  }

  /// Get complete user-friendly message with recovery suggestions
  String get completeMessage => userFriendlyMessage + formattedRecoverySuggestions;
}
