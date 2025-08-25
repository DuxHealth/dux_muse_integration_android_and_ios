import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/connection_state.dart';
import 'package:muse_app/models/connection_state_machine.dart';

void main() {
  group('ConnectionStateMachine', () {
    late ConnectionStateMachine stateMachine;

    setUp(() {
      stateMachine = ConnectionStateMachine();
    });

    group('Initialization', () {
      test('should initialize with disconnected state', () {
        expect(stateMachine.currentState, equals(ConnectionState.disconnected));
        expect(stateMachine.transitionHistory, isEmpty);
      });

      test('should initialize with custom initial state', () {
        final customMachine = ConnectionStateMachine(
          initialState: ConnectionState.connecting,
        );
        expect(customMachine.currentState, equals(ConnectionState.connecting));
      });
    });

    group('State Transitions', () {
      test('should allow valid transitions', () {
        expect(stateMachine.canTransitionTo(ConnectionState.connecting), isTrue);
        expect(stateMachine.canTransitionTo(ConnectionState.transitioning), isTrue);
        expect(stateMachine.canTransitionTo(ConnectionState.connected), isFalse);
      });

      test('should perform valid transitions', () {
        final success = stateMachine.transitionTo(
          ConnectionState.connecting,
          reason: 'User initiated connection',
        );

        expect(success, isTrue);
        expect(stateMachine.currentState, equals(ConnectionState.connecting));
        expect(stateMachine.transitionHistory, hasLength(1));
        expect(stateMachine.lastTransition?.reason, equals('User initiated connection'));
      });

      test('should reject invalid transitions', () {
        final success = stateMachine.transitionTo(ConnectionState.connected);
        expect(success, isFalse);
        expect(stateMachine.currentState, equals(ConnectionState.disconnected));
        expect(stateMachine.transitionHistory, isEmpty);
      });

      test('should track transition history', () {
        stateMachine.transitionTo(ConnectionState.connecting);
        stateMachine.transitionTo(ConnectionState.connected);
        stateMachine.transitionTo(ConnectionState.disconnected);

        expect(stateMachine.transitionHistory, hasLength(3));
        expect(stateMachine.currentState, equals(ConnectionState.disconnected));
      });
    });

    group('Force Transitions', () {
      test('should allow forced transitions', () {
        stateMachine.forceTransitionTo(
          ConnectionState.connected,
          reason: 'Recovery from error state',
        );

        expect(stateMachine.currentState, equals(ConnectionState.connected));
        expect(stateMachine.transitionHistory, hasLength(1));
        expect(stateMachine.lastTransition?.reason, equals('Recovery from error state'));
      });
    });

    group('State Duration', () {
      test('should calculate current state duration', () async {
        stateMachine.transitionTo(ConnectionState.connecting);
        
        await Future.delayed(Duration(milliseconds: 100));
        
        final duration = stateMachine.getCurrentStateDuration();
        expect(duration, isNotNull);
        expect(duration!.inMilliseconds, greaterThanOrEqualTo(100));
      });

      test('should return null duration for initial state', () {
        final duration = stateMachine.getCurrentStateDuration();
        expect(duration, isNull);
      });
    });

    group('Connection Statistics', () {
      test('should calculate total connection time', () {
        // Simulate connection cycle
        stateMachine.transitionTo(ConnectionState.connecting);
        stateMachine.transitionTo(ConnectionState.connected);
        stateMachine.transitionTo(ConnectionState.disconnected);

        final stats = stateMachine.getConnectionStats();
        expect(stats['totalConnections'], equals(1));
        expect(stats['totalFailures'], equals(0));
        expect(stats['successRate'], equals(100.0));
      });

      test('should handle multiple connection attempts', () {
        // Simulate failed connection attempts
        stateMachine.transitionTo(ConnectionState.connecting);
        stateMachine.transitionTo(ConnectionState.failed);
        stateMachine.transitionTo(ConnectionState.connecting);
        stateMachine.transitionTo(ConnectionState.connected);

        final stats = stateMachine.getConnectionStats();
        expect(stats['totalConnections'], equals(1));
        expect(stats['totalFailures'], equals(1));
        expect(stats['successRate'], equals(50.0));
      });
    });

    group('State Validation', () {
      test('should validate consistent state', () {
        stateMachine.transitionTo(ConnectionState.connecting);
        stateMachine.transitionTo(ConnectionState.connected);
        
        expect(stateMachine.validateState(), isTrue);
      });

      test('should detect inconsistent state', () {
        // Create a valid transition first
        stateMachine.transitionTo(ConnectionState.connecting);
        stateMachine.transitionTo(ConnectionState.connected);
        
        // Force a transition that violates our state machine rules
        // connected -> connecting is not allowed in our transition rules
        stateMachine.forceTransitionTo(ConnectionState.connecting);
        
        // This should be detected as invalid because connected->connecting is not allowed
        expect(stateMachine.validateState(), isFalse);
      });
    });

    group('Serialization', () {
      test('should serialize and deserialize correctly', () {
        stateMachine.transitionTo(ConnectionState.connecting, reason: 'Test');
        stateMachine.transitionTo(ConnectionState.connected);

        final serialized = stateMachine.toMap();
        final newMachine = ConnectionStateMachine();
        newMachine.fromMap(serialized);

        expect(newMachine.currentState, equals(stateMachine.currentState));
        expect(newMachine.transitionHistory.length, equals(stateMachine.transitionHistory.length));
        
        // Check the first transition's reason, not the last one
        expect(newMachine.transitionHistory.first.reason, equals('Test'));
      });
    });

    group('Reset', () {
      test('should reset to initial state', () {
        stateMachine.transitionTo(ConnectionState.connecting);
        stateMachine.transitionTo(ConnectionState.connected);
        
        stateMachine.reset();
        
        expect(stateMachine.currentState, equals(ConnectionState.disconnected));
        expect(stateMachine.transitionHistory, isEmpty);
      });

      test('should reset to custom initial state', () {
        stateMachine.transitionTo(ConnectionState.connecting);
        
        stateMachine.reset(initialState: ConnectionState.failed);
        
        expect(stateMachine.currentState, equals(ConnectionState.failed));
        expect(stateMachine.transitionHistory, isEmpty);
      });
    });
  });
}



