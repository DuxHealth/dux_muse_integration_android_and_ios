import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/services/connection_error_handler.dart';

void main() {
  group('ConnectionErrorHandler', () {
    late ConnectionErrorHandler errorHandler;

    setUp(() {
      errorHandler = ConnectionErrorHandler();
    });

    group('Initialization', () {
      test('should initialize with default recovery strategies', () {
        // Test that all error categories have recovery strategies
        expect(errorHandler.getRecoveryStrategies(ConnectionErrorCategory.network), isNotEmpty);
        expect(errorHandler.getRecoveryStrategies(ConnectionErrorCategory.device), isNotEmpty);
        expect(errorHandler.getRecoveryStrategies(ConnectionErrorCategory.permission), isNotEmpty);
        expect(errorHandler.getRecoveryStrategies(ConnectionErrorCategory.timeout), isNotEmpty);
        expect(errorHandler.getRecoveryStrategies(ConnectionErrorCategory.unknown), isNotEmpty);
      });

      test('should have no error history initially', () {
        expect(errorHandler.getAllErrorSummary()['totalDevicesWithErrors'], equals(0));
      });
    });

    group('Error Recording', () {
      test('should record error correctly', () {
        errorHandler.recordError(
          'test_device',
          ConnectionErrorCategory.network,
          'Bluetooth connection failed',
          severity: ErrorSeverity.medium,
          details: 'Timeout after 30 seconds',
        );

        final errors = errorHandler.getDeviceErrors('test_device');
        expect(errors, hasLength(1));
        
        final error = errors.first;
        expect(error.deviceId, equals('test_device'));
        expect(error.category, equals(ConnectionErrorCategory.network));
        expect(error.severity, equals(ErrorSeverity.medium));
        expect(error.message, equals('Bluetooth connection failed'));
        expect(error.details, equals('Timeout after 30 seconds'));
        expect(error.timestamp, isNotNull);
      });

      test('should record multiple errors for same device', () {
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Error 1');
        errorHandler.recordError('test_device', ConnectionErrorCategory.device, 'Error 2');

        final errors = errorHandler.getDeviceErrors('test_device');
        expect(errors, hasLength(2));
        expect(errors[0].category, equals(ConnectionErrorCategory.network));
        expect(errors[1].category, equals(ConnectionErrorCategory.device));
      });

      test('should record errors for different devices independently', () {
        errorHandler.recordError('device_1', ConnectionErrorCategory.network, 'Error 1');
        errorHandler.recordError('device_2', ConnectionErrorCategory.device, 'Error 2');

        expect(errorHandler.getDeviceErrors('device_1'), hasLength(1));
        expect(errorHandler.getDeviceErrors('device_2'), hasLength(1));
        expect(errorHandler.getAllErrorSummary()['totalDevicesWithErrors'], equals(2));
      });
    });

    group('Error Retrieval', () {
      test('should get recent errors with count limit', () {
        // Record 5 errors
        for (int i = 0; i < 5; i++) {
          errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Error $i');
        }

        final recentErrors = errorHandler.getRecentDeviceErrors('test_device', count: 3);
        expect(recentErrors, hasLength(3));
        expect(recentErrors.last.message, equals('Error 4')); // Most recent
      });

      test('should get errors by category', () {
        errorHandler.recordError('device_1', ConnectionErrorCategory.network, 'Network error');
        errorHandler.recordError('device_2', ConnectionErrorCategory.device, 'Device error');
        errorHandler.recordError('device_3', ConnectionErrorCategory.network, 'Another network error');

        final networkErrors = errorHandler.getErrorsByCategory(ConnectionErrorCategory.network);
        expect(networkErrors, hasLength(2));
        expect(networkErrors.every((e) => e.category == ConnectionErrorCategory.network), isTrue);
      });

      test('should get errors by severity', () {
        errorHandler.recordError('device_1', ConnectionErrorCategory.network, 'Low error', severity: ErrorSeverity.low);
        errorHandler.recordError('device_2', ConnectionErrorCategory.device, 'High error', severity: ErrorSeverity.high);
        errorHandler.recordError('device_3', ConnectionErrorCategory.network, 'Another low error', severity: ErrorSeverity.low);

        final lowErrors = errorHandler.getErrorsBySeverity(ErrorSeverity.low);
        expect(lowErrors, hasLength(2));
        expect(lowErrors.every((e) => e.severity == ErrorSeverity.low), isTrue);
      });
    });

    group('Recovery Strategies', () {
      test('should get recovery strategies for each category', () {
        final networkStrategies = errorHandler.getRecoveryStrategies(ConnectionErrorCategory.network);
        final deviceStrategies = errorHandler.getRecoveryStrategies(ConnectionErrorCategory.device);

        expect(networkStrategies, hasLength(2));
        expect(deviceStrategies, hasLength(2));

        // Check that network strategies include automatic and manual options
        expect(networkStrategies.any((s) => s.automatic), isTrue);
        expect(networkStrategies.any((s) => s.requiresUserAction), isTrue);
      });

      test('should get recommended recovery strategy for device', () {
        // Record multiple network errors to trigger network recovery strategy
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Network error 1');
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Network error 2');

        final recovery = errorHandler.getRecommendedRecovery('test_device');
        expect(recovery, isNotNull);
        expect(recovery!.name, equals('Retry Connection')); // Should prefer automatic strategy
        expect(recovery.automatic, isTrue);
      });

      test('should return null when no errors exist', () {
        final recovery = errorHandler.getRecommendedRecovery('test_device');
        expect(recovery, isNull);
      });

      test('should prefer automatic strategies when available', () {
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Network error');

        final recovery = errorHandler.getRecommendedRecovery('test_device');
        expect(recovery, isNotNull);
        expect(recovery!.automatic, isTrue);
        expect(recovery.name, equals('Retry Connection'));
      });
    });

    group('Error Statistics', () {
      test('should provide accurate error statistics', () {
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Network error', severity: ErrorSeverity.medium);
        errorHandler.recordError('test_device', ConnectionErrorCategory.device, 'Device error', severity: ErrorSeverity.high);

        final stats = errorHandler.getDeviceErrorStats('test_device');
        expect(stats['totalErrors'], equals(2));
        expect(stats['categoryBreakdown']['network'], equals(1));
        expect(stats['categoryBreakdown']['device'], equals(1));
        expect(stats['severityBreakdown']['medium'], equals(1));
        expect(stats['severityBreakdown']['high'], equals(1));
        expect(stats['hasCriticalErrors'], isFalse);
      });

      test('should detect critical errors', () {
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Critical error', severity: ErrorSeverity.critical);

        final stats = errorHandler.getDeviceErrorStats('test_device');
        expect(stats['hasCriticalErrors'], isTrue);
      });

      test('should handle empty error history', () {
        final stats = errorHandler.getDeviceErrorStats('test_device');
        expect(stats['totalErrors'], equals(0));
        expect(stats['categoryBreakdown'], isEmpty);
        expect(stats['severityBreakdown'], isEmpty);
        expect(stats['lastError'], isNull);
        expect(stats['hasCriticalErrors'], isFalse);
      });
    });

    group('Error Cleanup', () {
      test('should clear errors for specific device', () {
        errorHandler.recordError('device_1', ConnectionErrorCategory.network, 'Error 1');
        errorHandler.recordError('device_2', ConnectionErrorCategory.device, 'Error 2');

        errorHandler.clearDeviceErrors('device_1');
        
        expect(errorHandler.getDeviceErrors('device_1'), isEmpty);
        expect(errorHandler.getDeviceErrors('device_2'), hasLength(1));
        expect(errorHandler.getAllErrorSummary()['totalDevicesWithErrors'], equals(1));
      });

      test('should clear all errors', () {
        errorHandler.recordError('device_1', ConnectionErrorCategory.network, 'Error 1');
        errorHandler.recordError('device_2', ConnectionErrorCategory.device, 'Error 2');

        errorHandler.clearAllErrors();
        
        expect(errorHandler.getAllErrorSummary()['totalDevicesWithErrors'], equals(0));
        expect(errorHandler.getDeviceErrors('device_1'), isEmpty);
        expect(errorHandler.getDeviceErrors('device_2'), isEmpty);
      });
    });

    group('Error Summary', () {
      test('should provide summary of all errors', () {
        errorHandler.recordError('device_1', ConnectionErrorCategory.network, 'Error 1');
        errorHandler.recordError('device_2', ConnectionErrorCategory.device, 'Error 2');

        final summary = errorHandler.getAllErrorSummary();
        expect(summary['totalDevicesWithErrors'], equals(2));
        expect(summary['devices'], contains('device_1'));
        expect(summary['devices'], contains('device_2'));
      });

      test('should handle empty summary correctly', () {
        final summary = errorHandler.getAllErrorSummary();
        expect(summary['totalDevicesWithErrors'], equals(0));
        expect(summary['devices'], isEmpty);
      });
    });

    group('Edge Cases', () {
      test('should handle unknown error categories gracefully', () {
        // This should not throw an error
        final strategies = errorHandler.getRecoveryStrategies(ConnectionErrorCategory.unknown);
        expect(strategies, isNotEmpty);
      });

      test('should handle multiple errors of same category and severity', () {
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Error 1', severity: ErrorSeverity.medium);
        errorHandler.recordError('test_device', ConnectionErrorCategory.network, 'Error 2', severity: ErrorSeverity.medium);

        final stats = errorHandler.getDeviceErrorStats('test_device');
        expect(stats['totalErrors'], equals(2));
        expect(stats['categoryBreakdown']['network'], equals(2));
        expect(stats['severityBreakdown']['medium'], equals(2));
      });

      test('should handle errors with metadata', () {
        final metadata = {'retryCount': 3, 'lastAttempt': '2023-01-01'};
        errorHandler.recordError(
          'test_device',
          ConnectionErrorCategory.network,
          'Error with metadata',
          metadata: metadata,
        );

        final errors = errorHandler.getDeviceErrors('test_device');
        expect(errors.first.metadata, equals(metadata));
      });
    });
  });
}
