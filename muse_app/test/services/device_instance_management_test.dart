/// Tests for device instance management functionality
/// Verifies multiple device support, device pooling, listener management, and cleanup
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:muse_app/services/connection_state_manager.dart';
import 'package:muse_app/models/connection_state.dart';
import 'package:muse_app/services/connection_error_handler.dart';

void main() {
  group('Device Instance Management Tests', () {
    // Setup platform channel mocking for all tests
    setUp(() {
      // Mock platform channel responses (shared mock)
      TestWidgetsFlutterBinding.ensureInitialized();
      const MethodChannel('muse_methods').setMockMethodCallHandler((call) async {
        switch (call.method) {
          case 'initializeSDK':
            return true;
          case 'startDeviceScan':
            return true;
          case 'stopDeviceScan':
            return true;
          case 'connectDevice':
            final deviceId = call.arguments['deviceId'] as String?;
            if (deviceId != null && deviceId.isNotEmpty) {
              return true;
            }
            return false;
          case 'disconnectDevice':
            return true;
          case 'startDataStream':
            return true;
          case 'stopDataStream':
            return true;
          default:
            return null;
        }
      });
    });
    
    tearDown(() {
      // Clean up platform channel mock after each test
      const MethodChannel('muse_methods').setMockMethodCallHandler(null);
    });

    group('Device Instance Pooling', () {
      test('should create and manage multiple device instances', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        // Test device creation
        const deviceId1 = '00:11:22:33:44:55';
        const deviceId2 = 'AA:BB:CC:DD:EE:FF';
        
        // Initialize state manager
        await stateManager.initialize();
        
        // Create device instances through state updates
        await stateManager.updateDeviceState(
          deviceId1, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        // Verify both devices are managed
        expect(stateManager.getAllDeviceStates().length, equals(2));
        expect(stateManager.getAllDeviceStates().containsKey(deviceId1), isTrue);
        expect(stateManager.getAllDeviceStates().containsKey(deviceId2), isTrue);
      });

      test('should reuse existing device instances', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId = '00:11:22:33:44:55';
        
        await stateManager.initialize();
        
        // First state update creates instance
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.disconnected,
          reason: 'Initial discovery'
        );
        
        final firstInstance = stateManager.getDeviceStateMachine(deviceId);
        
        // Second state update should reuse instance
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        final secondInstance = stateManager.getDeviceStateMachine(deviceId);
        
        // Should be the same instance
        expect(identical(firstInstance, secondInstance), isTrue);
      });

      test('should handle device instance cleanup', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId = '00:11:22:33:44:55';
        
        await stateManager.initialize();
        
        // Create device instance
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        expect(stateManager.getAllDeviceStates().containsKey(deviceId), isTrue);
        
        // Clean up device
        await stateManager.clearAllStates();
        
        expect(stateManager.getAllDeviceStates().isEmpty, isTrue);
      });
    });

    group('Listener Management', () {
      test('should validate device instances before operations', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId = '00:11:22:33:44:55';
        
        await stateManager.initialize();
        
        // Device doesn't exist yet
        expect(stateManager.validateDeviceInstance(deviceId), isFalse);
        
        // Create device instance
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        // Now device should be valid
        expect(stateManager.validateDeviceInstance(deviceId), isTrue);
      });

      test('should prevent multiple active connections per device', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId = '00:11:22:33:44:55';
        
        await stateManager.initialize();
        
        // Device starts disconnected
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.disconnected,
          reason: 'Initial state'
        );
        
        expect(stateManager.canHaveActiveConnection(deviceId), isTrue);
        
        // Connect device - first connecting then connected
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.connected,
          reason: 'Connection successful'
        );
        
        // Device is now connected, cannot have another active connection
        expect(stateManager.canHaveActiveConnection(deviceId), isFalse);
      });

      test('should track primary active device', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId1 = '00:11:22:33:44:55';
        const deviceId2 = 'AA:BB:CC:DD:EE:FF';
        
        await stateManager.initialize();
        
        // No devices connected initially
        expect(stateManager.getPrimaryActiveDevice(), isNull);
        
        // Connect first device - first connecting then connected
        await stateManager.updateDeviceState(
          deviceId1, 
          ConnectionState.connecting,
          reason: 'First device connecting'
        );
        
        await stateManager.updateDeviceState(
          deviceId1, 
          ConnectionState.connected,
          reason: 'First device connected'
        );
        
        expect(stateManager.getPrimaryActiveDevice(), equals(deviceId1));
        expect(stateManager.isPrimaryActiveDevice(deviceId1), isTrue);
        expect(stateManager.isPrimaryActiveDevice(deviceId2), isFalse);
        
        // Connect second device
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.connected,
          reason: 'Second device connected'
        );
        
        // First device remains primary
        expect(stateManager.getPrimaryActiveDevice(), equals(deviceId1));
        expect(stateManager.isPrimaryActiveDevice(deviceId1), isTrue);
        expect(stateManager.isPrimaryActiveDevice(deviceId2), isFalse);
      });
    });

    group('Multiple Device Scenarios', () {
      test('should manage multiple devices in different states', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId1 = '00:11:22:33:44:55';
        const deviceId2 = 'AA:BB:CC:DD:EE:FF';
        const deviceId3 = '11:22:33:44:55:66';
        
        await stateManager.initialize();
        
        // Device 1: Connecting
        await stateManager.updateDeviceState(
          deviceId1, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        // Device 2: First connecting, then connected
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.connected,
          reason: 'Connection successful'
        );
        
        // Device 3: Disconnected
        await stateManager.updateDeviceState(
          deviceId3, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        // Verify states
        expect(stateManager.getDevicesInState(ConnectionState.connecting), contains(deviceId1));
        expect(stateManager.getDevicesInState(ConnectionState.connected), contains(deviceId2));
        expect(stateManager.getDevicesInState(ConnectionState.disconnected), contains(deviceId3));
        
        // Verify counts
        expect(stateManager.getConnectingDevices().length, equals(1));
        expect(stateManager.getConnectedDevices().length, equals(1));
        expect(stateManager.hasConnectedDevices, isTrue);
        expect(stateManager.hasConnectingDevices, isTrue);
      });

      test('should get available devices for connection', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId1 = '00:11:22:33:44:55';
        const deviceId2 = 'AA:BB:CC:DD:EE:FF';
        const deviceId3 = '11:22:33:44:55:66';
        
        await stateManager.initialize();
        
        // Device 1: Disconnected (available)
        await stateManager.updateDeviceState(
          deviceId1, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        // Device 2: Connected (not available) - first connecting then connected
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.connected,
          reason: 'Connection successful'
        );
        
        // Device 3: Failed (available if can retry)
        await stateManager.updateDeviceState(
          deviceId3, 
          ConnectionState.failed,
          reason: 'Connection failed'
        );
        
        final availableDevices = stateManager.getAvailableDevices();
        
        // Should include disconnected and failed devices
        expect(availableDevices, contains(deviceId1));
        expect(availableDevices, contains(deviceId3));
        expect(availableDevices, isNot(contains(deviceId2)));
      });

      test('should get devices ready for data streaming', () async {
        // Create fresh isolated instance for THIS test only
        final localStateManager = ConnectionStateManager();
        localStateManager.enableTestMode();
        await localStateManager.initialize();
        
        const localDeviceId1 = '00:11:22:33:44:55';
        const localDeviceId2 = 'AA:BB:CC:DD:EE:FF';
        const localDeviceId3 = '11:22:33:44:55:66';
        
        // Device 1: Connecting (not ready)
        await localStateManager.updateDeviceState(
          localDeviceId1, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        // Device 2: Connected (ready) - first connecting then connected
        await localStateManager.updateDeviceState(
          localDeviceId2, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        await localStateManager.updateDeviceState(
          localDeviceId2, 
          ConnectionState.connected,
          reason: 'Connection successful'
        );
        
        // Device 3: Disconnected (not ready)
        await localStateManager.updateDeviceState(
          localDeviceId3, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        final readyDevices = localStateManager.getDataStreamReadyDevices();
        
        // Only connected devices should be ready
        expect(readyDevices, contains(localDeviceId2));
        expect(readyDevices, isNot(contains(localDeviceId1)));
        expect(readyDevices, isNot(contains(localDeviceId3)));
      });
    });

    group('Device Instance Validation', () {
      test('should validate device instances correctly', () async {
        // Create fresh isolated instance for THIS test only
        final localStateManager = ConnectionStateManager();
        localStateManager.enableTestMode();
        await localStateManager.initialize();
        
        const localDeviceId = '00:11:22:33:44:55';
        
        // Non-existent device should fail validation
        expect(localStateManager.validateDeviceInstance(localDeviceId), isFalse);
        
        // Create device instance
        await localStateManager.updateDeviceState(
          localDeviceId, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        // Existing device should pass validation
        expect(localStateManager.validateDeviceInstance(localDeviceId), isTrue);
      });

      test('should get comprehensive device instance summary', () async {
        // Create fresh isolated instance for THIS test only
        final localStateManager = ConnectionStateManager();
        localStateManager.enableTestMode();
        await localStateManager.initialize();
        
        const localDeviceId = '00:11:22:33:44:55';
        
        // Create device instance
        await localStateManager.updateDeviceState(
          localDeviceId, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        final summary = localStateManager.getDeviceInstanceSummary(localDeviceId);
        
        // Verify summary contains expected fields
        expect(summary['deviceId'], equals(localDeviceId));
        expect(summary['hasStateMachine'], isTrue);
        expect(summary['currentState'], equals('connecting'));
        expect(summary['canHaveActiveConnection'], isFalse); // Connecting state
        expect(summary['isPrimaryActive'], isFalse); // Not connected yet
        expect(summary['validationStatus'], isTrue);
      });

      test('should handle validation errors gracefully', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const invalidDeviceId = '';
        
        await stateManager.initialize();
        
        // Empty device ID should fail validation
        expect(stateManager.validateDeviceInstance(invalidDeviceId), isFalse);
        
        // Should not crash when getting summary for invalid device
        final summary = stateManager.getDeviceInstanceSummary(invalidDeviceId);
        expect(summary['deviceId'], equals(invalidDeviceId));
        expect(summary.containsKey('error'), isTrue);
      });
    });

    group('Global State Synchronization', () {
      test('should update global state based on device states', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId = '00:11:22:33:44:55';
        
        await stateManager.initialize();
        
        // Initially no devices, global state should be disconnected
        expect(stateManager.globalStateMachine.currentState, equals(ConnectionState.disconnected));
        
        // Add device in connecting state
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        // Global state should update to connecting
        expect(stateManager.globalStateMachine.currentState, equals(ConnectionState.connecting));
        
        // Device connects successfully
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.connected,
          reason: 'Connection successful'
        );
        
        // Global state should update to connected
        expect(stateManager.globalStateMachine.currentState, equals(ConnectionState.connected));
      });

      test('should maintain global state consistency with multiple devices', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId1 = '00:11:22:33:44:55';
        const deviceId2 = 'AA:BB:CC:DD:EE:FF';
        
        await stateManager.initialize();
        
        // Both devices connecting
        await stateManager.updateDeviceState(
          deviceId1, 
          ConnectionState.connecting,
          reason: 'First device connecting'
        );
        
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.connecting,
          reason: 'Second device connecting'
        );
        
        // Global state should be connecting
        expect(stateManager.globalStateMachine.currentState, equals(ConnectionState.connecting));
        
        // First device connects, second still connecting
        await stateManager.updateDeviceState(
          deviceId1, 
          ConnectionState.connected,
          reason: 'First device connected'
        );
        
        // Global state should be connected (first device connected)
        expect(stateManager.globalStateMachine.currentState, equals(ConnectionState.connected));
        
        // Second device connects
        await stateManager.updateDeviceState(
          deviceId2, 
          ConnectionState.connected,
          reason: 'Second device connected'
        );
        
        // Global state should be connected
        expect(stateManager.globalStateMachine.currentState, equals(ConnectionState.connected));
      });
    });

    group('Error Handling and Recovery', () {
      test('should handle connection failures gracefully', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId = '00:11:22:33:44:55';
        
        await stateManager.initialize();
        
        // Device starts connecting
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.connecting,
          reason: 'Connection attempt'
        );
        
        // Connection fails
        await stateManager.handleConnectionFailure(
          deviceId,
          'Connection timeout',
          category: ConnectionErrorCategory.timeout,
          severity: ErrorSeverity.medium,
        );
        
        // Device should be in failed state
        expect(stateManager.getDeviceStateMachine(deviceId).currentState, equals(ConnectionState.failed));
        
        // Device should still be valid for retry
        expect(stateManager.validateDeviceInstance(deviceId), isTrue);
      });

      test('should recover from inconsistent states', () async {
        // Create isolated instance for THIS test only
        final stateManager = ConnectionStateManager();
        stateManager.enableTestMode();
        
        const deviceId = '00:11:22:33:44:55';
        
        await stateManager.initialize();
        
        // Create device instance
        await stateManager.updateDeviceState(
          deviceId, 
          ConnectionState.disconnected,
          reason: 'Device discovered'
        );
        
        // Force invalid state (bypassing validation)
        await stateManager.forceUpdateDeviceState(
          deviceId, 
          ConnectionState.connected,
          reason: 'Forced invalid state'
        );
        
        // State should be invalid
        expect(stateManager.validateAllStates(), isFalse);
        
        // Recover states
        await stateManager.recoverStates();
        
        // States should be valid after recovery
        expect(stateManager.validateAllStates(), isTrue);
      });
    });
  });
}
