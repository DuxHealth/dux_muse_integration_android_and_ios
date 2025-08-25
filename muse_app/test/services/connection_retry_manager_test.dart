import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/connection_state.dart';
import 'package:muse_app/services/connection_retry_manager.dart';

void main() {
  group('ConnectionRetryManager', () {
    late ConnectionRetryManager retryManager;

    setUp(() {
      retryManager = ConnectionRetryManager();
    });

    group('Initialization', () {
      test('should initialize with default configuration', () {
        final config = retryManager.getRetryConfig('test_device');
        expect(config.maxAttempts, equals(3));
        expect(config.initialDelay, equals(const Duration(seconds: 2)));
        expect(config.backoffMultiplier, equals(2.0));
        expect(config.maxDelay, equals(const Duration(minutes: 5)));
        expect(config.timeout, equals(const Duration(seconds: 30)));
      });

      test('should have no retry history initially', () {
        expect(retryManager.hasPendingRetries, isFalse);
        expect(retryManager.getDevicesWithRetries(), isEmpty);
      });
    });

    group('Retry Configuration', () {
      test('should set custom retry configuration for device', () {
        final customConfig = const RetryConfig(
          maxAttempts: 5,
          initialDelay: Duration(seconds: 1),
          backoffMultiplier: 1.5,
        );

        retryManager.setRetryConfig('custom_device', customConfig);
        final retrievedConfig = retryManager.getRetryConfig('custom_device');

        expect(retrievedConfig.maxAttempts, equals(5));
        expect(retrievedConfig.initialDelay, equals(const Duration(seconds: 1)));
        expect(retrievedConfig.backoffMultiplier, equals(1.5));
      });

      test('should fall back to default config for unknown device', () {
        final config = retryManager.getRetryConfig('unknown_device');
        expect(config.maxAttempts, equals(3));
        expect(config.initialDelay, equals(const Duration(seconds: 2)));
      });
    });

    group('Retry Attempts', () {
      test('should record retry attempt correctly', () {
        retryManager.recordRetryAttempt(
          'test_device',
          ConnectionState.connecting,
          reason: 'Connection timeout',
        );

        final stats = retryManager.getRetryStats('test_device');
        expect(stats['totalAttempts'], equals(1));
        expect(stats['remainingAttempts'], equals(2));
        expect(stats['nextRetryAvailable'], isFalse); // ← Should be false due to delay
        expect(stats['lastAttempt'], isNotNull);
        expect(stats['estimatedNextRetry'], isNotNull); // ← Should have estimated retry time
      });

      test('should track multiple retry attempts', () {
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);

        final stats = retryManager.getRetryStats('test_device');
        expect(stats['totalAttempts'], equals(2));
        expect(stats['remainingAttempts'], equals(1));
      });

      test('should handle multiple devices independently', () {
        retryManager.recordRetryAttempt('device_1', ConnectionState.connecting);
        retryManager.recordRetryAttempt('device_2', ConnectionState.connecting);

        expect(retryManager.getRetryStats('device_1')['totalAttempts'], equals(1));
        expect(retryManager.getRetryStats('device_2')['totalAttempts'], equals(1));
        expect(retryManager.getDevicesWithRetries(), containsAll(['device_1', 'device_2']));
      });
    });

    group('Retry Validation', () {
      test('should allow retry when under max attempts', () {
        expect(retryManager.canRetry('test_device'), isTrue);
      });

      test('should prevent retry when max attempts exceeded', () {
        // Record 3 attempts (max allowed)
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);

        expect(retryManager.canRetry('test_device'), isFalse);
      });

      test('should respect retry delay timing', () {
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        
        // Should not be able to retry immediately
        expect(retryManager.canRetry('test_device'), isFalse);
      });
    });

    group('Retry Statistics', () {
      test('should provide accurate retry statistics', () {
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        
        final stats = retryManager.getRetryStats('test_device');
        expect(stats['totalAttempts'], equals(1));
        expect(stats['remainingAttempts'], equals(2));
        expect(stats['lastAttempt'], isNotNull);
        expect(stats['nextRetryAvailable'], isFalse);
        expect(stats['estimatedNextRetry'], isNotNull);
      });

      test('should handle empty retry history', () {
        final stats = retryManager.getRetryStats('test_device');
        expect(stats['totalAttempts'], equals(0));
        expect(stats['remainingAttempts'], equals(3));
        expect(stats['lastAttempt'], isNull);
        expect(stats['nextRetryAvailable'], isTrue);
        expect(stats['estimatedNextRetry'], isNull);
      });
    });

    group('Retry Reset', () {
      test('should reset retries for specific device', () {
        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        expect(retryManager.getRetryStats('test_device')['totalAttempts'], equals(1));

        retryManager.resetRetries('test_device');
        expect(retryManager.getRetryStats('test_device')['totalAttempts'], equals(0));
        expect(retryManager.getDevicesWithRetries(), isEmpty);
      });

      test('should clear all retries', () {
        retryManager.recordRetryAttempt('device_1', ConnectionState.connecting);
        retryManager.recordRetryAttempt('device_2', ConnectionState.connecting);

        retryManager.clearAllRetries();
        expect(retryManager.hasPendingRetries, isFalse);
        expect(retryManager.getDevicesWithRetries(), isEmpty);
      });
    });

    group('Retry Summary', () {
      test('should provide summary of all retry attempts', () {
        retryManager.recordRetryAttempt('device_1', ConnectionState.connecting);
        retryManager.recordRetryAttempt('device_2', ConnectionState.connecting);

        final summary = retryManager.getAllRetrySummary();
        expect(summary['totalDevicesWithRetries'], equals(2));
        expect(summary['devices'], contains('device_1'));
        expect(summary['devices'], contains('device_2'));
      });

      test('should handle empty summary correctly', () {
        final summary = retryManager.getAllRetrySummary();
        expect(summary['totalDevicesWithRetries'], equals(0));
        expect(summary['devices'], isEmpty);
      });
    });

    group('Edge Cases', () {
      test('should handle very long delays correctly', () {
        final longDelayConfig = const RetryConfig(
          maxDelay: Duration(seconds: 1),
          backoffMultiplier: 10.0,
        );
        retryManager.setRetryConfig('test_device', longDelayConfig);

        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        final stats = retryManager.getRetryStats('test_device');
        
        // Should respect max delay
        expect(stats['requiredDelay'], lessThanOrEqualTo(1));
      });

      test('should handle zero delay configuration', () {
        final zeroDelayConfig = const RetryConfig(initialDelay: Duration.zero);
        retryManager.setRetryConfig('test_device', zeroDelayConfig);

        retryManager.recordRetryAttempt('test_device', ConnectionState.connecting);
        expect(retryManager.canRetry('test_device'), isTrue);
      });
    });
  });
}
