/// Integration tests for MuseController with ConnectionStateManager.
/// 
/// Tests that verify the controller properly delegates connection state updates
/// to the ConnectionStateManager while maintaining existing behavior.

import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/services/logging_service.dart';
import 'package:muse_app/services/connection_state_manager.dart';
import 'package:muse_app/services/connection_error_handler.dart';
import 'package:muse_app/models/connection_state.dart';
import 'package:muse_app/models/muse_error_event.dart';

void main() {
  group('MuseController ConnectionStateManager Integration', () {
    late MuseController controller;
    late MusePlatformChannel mockChannel;
    late LoggingService mockLog;

    setUp(() {
      mockChannel = MusePlatformChannel();
      mockLog = LoggingService();
      controller = MuseController(
        channel: mockChannel,
        log: mockLog,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('should update ConnectionStateManager when connection status changes', () async {
      // Arrange
      const deviceId = '00:11:22:33:44:55';
      
      // Simulate device discovery first
      final discoveryEvent = {
        'type': 'deviceDiscovery',
        'data': {
          'devices': [
            {
              'id': deviceId,
              'name': 'Muse-1234',
              'address': deviceId,
              'isConnected': false,
              'connectionState': 'DISCONNECTED',
              'rssi': -50,
              'model': 'Muse 2',
              'firmwareVersion': '1.0.0',
              'batteryLevel': 80,
              'lastSeen': DateTime.now().millisecondsSinceEpoch,
              'isPaired': true,
            }
          ],
          'scanActive': false,
        }
      };

      // Process device discovery
      controller.handleEventForTesting(discoveryEvent);

      // Wait for state manager to be initialized
      await Future.delayed(Duration(milliseconds: 100));

      // Act - Simulate connection status change
      final connectionEvent = {
        'type': 'connectionStatus',
        'data': {
          'id': deviceId,
          'connectionState': 'CONNECTED',
        }
      };

      // Process connection status
      controller.handleEventForTesting(connectionEvent);

      // Wait for async state update
      await Future.delayed(Duration(milliseconds: 200));

      // Assert - Check that state manager was updated
      final stateMachine = controller.stateManagerForTesting.getDeviceStateMachine(deviceId);
      expect(stateMachine.currentState, ConnectionState.connected);
      
      // Verify the transition was recorded
      expect(stateMachine.transitionHistory, isNotEmpty);
      final lastTransition = stateMachine.lastTransition;
      expect(lastTransition?.toState, ConnectionState.connected);
      expect(lastTransition?.reason, 'Platform connection status update');
    });

    test('should handle multiple connection state transitions', () async {
      // Arrange
      const deviceId = '00:11:22:33:44:55';
      
      // Simulate device discovery
      final discoveryEvent = {
        'type': 'deviceDiscovery',
        'data': {
          'devices': [
            {
              'id': deviceId,
              'name': 'Muse-1234',
              'address': deviceId,
              'isConnected': false,
              'connectionState': 'DISCONNECTED',
              'rssi': -50,
              'model': 'Muse 2',
              'firmwareVersion': '1.0.0',
              'batteryLevel': 80,
              'lastSeen': DateTime.now().millisecondsSinceEpoch,
              'isPaired': true,
            }
          ],
          'scanActive': false,
        }
      };

      controller.handleEventForTesting(discoveryEvent);
      await Future.delayed(Duration(milliseconds: 100));

      // Act - Simulate connection lifecycle
      final states = ['CONNECTING', 'CONNECTED', 'DISCONNECTING', 'DISCONNECTED'];
      final expectedEnums = [
        ConnectionState.connecting,
        ConnectionState.connected,
        ConnectionState.transitioning,
        ConnectionState.disconnected,
      ];

      for (int i = 0; i < states.length; i++) {
        final connectionEvent = {
          'type': 'connectionStatus',
          'data': {
            'id': deviceId,
            'connectionState': states[i],
          }
        };

        controller.handleEventForTesting(connectionEvent);
        await Future.delayed(Duration(milliseconds: 50));

        // Assert
        final stateMachine = controller.stateManagerForTesting.getDeviceStateMachine(deviceId);
        expect(stateMachine.currentState, expectedEnums[i]);
      }

      // Verify all transitions were recorded
      final stateMachine = controller.stateManagerForTesting.getDeviceStateMachine(deviceId);
      expect(stateMachine.transitionHistory.length, states.length);
    });

    test('should handle unknown connection states gracefully', () async {
      // Arrange
      const deviceId = '00:11:22:33:44:55';
      
      // Simulate device discovery
      final discoveryEvent = {
        'type': 'deviceDiscovery',
        'data': {
          'devices': [
            {
              'id': deviceId,
              'name': 'Muse-1234',
              'address': deviceId,
              'isConnected': false,
              'connectionState': 'DISCONNECTED',
              'rssi': -50,
              'model': 'Muse 2',
              'firmwareVersion': '1.0.0',
              'batteryLevel': 80,
              'lastSeen': DateTime.now().millisecondsSinceEpoch,
              'isPaired': true,
            }
          ],
          'scanActive': false,
        }
      };

      controller.handleEventForTesting(discoveryEvent);
      await Future.delayed(Duration(milliseconds: 100));

      // Act - Simulate unknown connection state
      final connectionEvent = {
        'type': 'connectionStatus',
        'data': {
          'id': deviceId,
          'connectionState': 'UNKNOWN_STATE',
        }
      };

      controller.handleEventForTesting(connectionEvent);
      await Future.delayed(Duration(milliseconds: 100));

      // Assert - Should default to disconnected
      final stateMachine = controller.stateManagerForTesting.getDeviceStateMachine(deviceId);
      expect(stateMachine.currentState, ConnectionState.disconnected);
    });

    test('should initialize ConnectionStateManager on construction', () {
      // Assert - State manager should be available
      expect(controller.stateManagerForTesting, isNotNull);
      
      // Verify it's a fresh instance (not null)
      expect(controller.stateManagerForTesting, isA<ConnectionStateManager>());
    });
  });

  group('MuseController RetryManager Integration', () {
    late MuseController controller;
    late MusePlatformChannel mockChannel;
    late LoggingService mockLog;

    setUp(() {
      mockChannel = MusePlatformChannel();
      mockLog = LoggingService();
      controller = MuseController(
        channel: mockChannel,
        log: mockLog,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('should delegate scan retry status to ConnectionRetryManager', () {
      // Act
      final status = controller.getScanRetryStatus();

      // Assert
      expect(status, isA<Map<String, dynamic>>());
      expect(status['isRetrying'], isFalse);
      expect(status['currentAttempt'], 0);
      expect(status['maxAttempts'], 3);
      expect(status['remainingAttempts'], 3);
      expect(status['status'], 'Ready to scan');
    });

    test('should delegate device retry stats to ConnectionRetryManager', () {
      // Arrange
      const deviceId = '00:11:22:33:44:55';

      // Act
      final stats = controller.getDeviceRetryStats(deviceId);

      // Assert
      expect(stats, isA<Map<String, dynamic>>());
      expect(stats['deviceId'], deviceId);
      expect(stats['totalAttempts'], 0);
      expect(stats['successfulAttempts'], 0);
      expect(stats['failedAttempts'], 0);
    });

    test('should delegate all retry stats to ConnectionRetryManager', () {
      // Act
      final allStats = controller.getAllRetryStats();

      // Assert
      expect(allStats, isA<Map<String, dynamic>>());
      expect(allStats['totalDevices'], 0);
      expect(allStats['totalAttempts'], 0);
      expect(allStats['successfulAttempts'], 0);
      expect(allStats['failedAttempts'], 0);
    });

    test('should delegate auto-reconnect operations to ConnectionRetryManager', () {
      // Arrange
      const deviceId = '00:11:22:33:44:55';

      // Act & Assert - These should not throw exceptions
      expect(() => controller.startAutoReconnectForTesting(deviceId), returnsNormally);
      expect(() => controller.stopAutoReconnectForTesting(deviceId), returnsNormally);
    });

    test('should delegate scan retry operations to ConnectionRetryManager', () {
      // Act & Assert - These should not throw exceptions
      expect(() => controller.retryManagerForTesting.resetScanRetryCount(), returnsNormally);
      expect(() => controller.retryManagerForTesting.scheduleScanRetry(() async {}), returnsNormally);
    });
  });

  group('MuseController ErrorHandler Integration', () {
    late MuseController controller;
    late MusePlatformChannel mockChannel;
    late LoggingService mockLog;

    setUp(() {
      mockChannel = MusePlatformChannel();
      mockLog = LoggingService();
      controller = MuseController(
        channel: mockChannel,
        log: mockLog,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('should delegate device error stats to ConnectionErrorHandler', () {
      // Arrange
      const deviceId = '00:11:22:33:44:55';

      // Act
      final stats = controller.getDeviceErrorStats(deviceId);

      // Assert
      expect(stats, isA<Map<String, dynamic>>());
      expect(stats['deviceId'], deviceId);
      expect(stats['totalErrors'], 0);
      expect(stats['categories'], isA<Map<String, int>>());
      expect(stats['severities'], isA<Map<String, int>>());
    });

    test('should delegate all error stats to ConnectionErrorHandler', () {
      // Act
      final allStats = controller.getAllErrorStats();

      // Assert
      expect(allStats, isA<Map<String, dynamic>>());
      expect(allStats['totalDevicesWithErrors'], 0);
      expect(allStats['devices'], isA<Map<String, dynamic>>());
    });

    test('should delegate general error handling to ConnectionErrorHandler', () {
      // Arrange
      const errorMessage = 'Test connection error';

      // Act
      final processedError = controller.errorHandlerForTesting.handleError(
        errorMessage: errorMessage,
        isRecoverable: true,
      );

      // Assert
      expect(processedError, isA<ProcessedError>());
      expect(processedError.originalMessage, errorMessage);
      expect(processedError.isRecoverable, true);
      expect(processedError.userFriendlyMessage, isNotEmpty);
      expect(processedError.recoverySuggestions, isA<List<String>>());
    });

    test('should delegate typed error handling to ConnectionErrorHandler', () {
      // Arrange
      const deviceId = '00:11:22:33:44:55';
      final errorEvent = MuseErrorEvent(
        deviceId: deviceId,
        code: 'CONNECT_FAILURE',
        message: 'Connection failed',
        operation: 'connect',
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );

      // Act
      final processedError = controller.errorHandlerForTesting.handleTypedError(errorEvent);

      // Assert
      expect(processedError, isA<ProcessedError>());
      expect(processedError.deviceId, deviceId);
      expect(processedError.originalMessage, 'Connection failed');
      expect(processedError.category, ConnectionErrorCategory.network);
      expect(processedError.severity, ErrorSeverity.high);
    });

    test('should delegate operation error handling to ConnectionErrorHandler', () {
      // Arrange
      const deviceId = '00:11:22:33:44:55';
      final eventData = {
        'error': 'Device not found',
        'code': 'DEVICE_NOT_FOUND',
        'details': 'Device is not in range',
        'deviceId': deviceId,
      };

      // Act
      final processedError = controller.errorHandlerForTesting.handleOperationError(eventData);

      // Assert
      expect(processedError, isA<ProcessedError>());
      expect(processedError.deviceId, deviceId);
      expect(processedError.originalMessage, 'Device not found');
      expect(processedError.category, ConnectionErrorCategory.device);
      expect(processedError.severity, ErrorSeverity.high);
      expect(processedError.userFriendlyMessage, contains('Device not found'));
      expect(processedError.recoverySuggestions, isNotEmpty);
    });

    test('should provide user-friendly error messages with recovery suggestions', () {
      // Arrange
      const errorMessage = 'Connection timeout occurred';

      // Act
      final processedError = controller.errorHandlerForTesting.handleError(
        errorMessage: errorMessage,
        isRecoverable: true,
      );

      // Assert
      expect(processedError.completeMessage, contains('Connection timeout'));
      expect(processedError.completeMessage, contains('Suggestions:'));
      expect(processedError.formattedRecoverySuggestions, isNotEmpty);
    });
  });
}
