/// Integration tests for MuseController with ConnectionStateManager.
/// 
/// Tests that verify the controller properly delegates connection state updates
/// to the ConnectionStateManager while maintaining existing behavior.

import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/services/logging_service.dart';
import 'package:muse_app/services/connection_state_manager.dart';
import 'package:muse_app/models/connection_state.dart';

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
}
