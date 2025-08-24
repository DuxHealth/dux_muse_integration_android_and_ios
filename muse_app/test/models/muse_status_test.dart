import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/muse_status.dart';

void main() {
  group('MuseConnectionState', () {
    test('should have correct enum values', () {
      expect(MuseConnectionState.disconnected, isNotNull);
      expect(MuseConnectionState.connecting, isNotNull);
      expect(MuseConnectionState.connected, isNotNull);
      expect(MuseConnectionState.streaming, isNotNull);
      expect(MuseConnectionState.error, isNotNull);
    });
  });

  group('MuseStatus', () {
    test('should create MuseStatus with required parameters', () {
      final status = MuseStatus(
        connectionState: MuseConnectionState.connected,
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
      );
      
      expect(status.connectionState, equals(MuseConnectionState.connected));
      expect(status.timestamp, equals(DateTime(2024, 1, 1, 12, 0, 0)));
      expect(status.deviceId, isNull);
      expect(status.deviceName, isNull);
      expect(status.errorMessage, isNull);
    });

    test('should create MuseStatus with all parameters', () {
      final status = MuseStatus(
        connectionState: MuseConnectionState.connected,
        deviceId: 'device-123',
        deviceName: 'My Muse Device',
        errorMessage: 'No errors',
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
      );
      
      expect(status.connectionState, equals(MuseConnectionState.connected));
      expect(status.deviceId, equals('device-123'));
      expect(status.deviceName, equals('My Muse Device'));
      expect(status.errorMessage, equals('No errors'));
      expect(status.timestamp, equals(DateTime(2024, 1, 1, 12, 0, 0)));
    });

    test('should serialize and deserialize correctly', () {
      final status = MuseStatus(
        connectionState: MuseConnectionState.connected,
        deviceId: 'device-123',
        deviceName: 'My Muse Device',
        errorMessage: 'No errors',
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
      );
      
      final map = status.toMap();
      final deserialized = MuseStatus.fromMap(map);
      
      expect(deserialized.connectionState, equals(status.connectionState));
      expect(deserialized.deviceId, equals(status.deviceId));
      expect(deserialized.deviceName, equals(status.deviceName));
      expect(deserialized.errorMessage, equals(status.errorMessage));
      expect(deserialized.timestamp, equals(status.timestamp));
    });

    test('should handle missing optional fields in fromMap', () {
      final map = {
        'connectionState': 'connected',
        'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
      };
      
      final status = MuseStatus.fromMap(map);
      
      expect(status.connectionState, equals(MuseConnectionState.connected));
      expect(status.timestamp, equals(DateTime(2024, 1, 1, 12, 0, 0)));
      expect(status.deviceId, isNull);
      expect(status.deviceName, isNull);
      expect(status.errorMessage, isNull);
    });

    test('should handle missing timestamp in fromMap', () {
      final map = {
        'connectionState': 'connected',
      };
      
      final status = MuseStatus.fromMap(map);
      
      expect(status.timestamp, equals(DateTime.fromMillisecondsSinceEpoch(0)));
    });

    test('should handle all connection states correctly', () {
      final states = [
        'disconnected',
        'connecting',
        'connected',
        'streaming',
        'error',
      ];
      
      for (final state in states) {
        final map = {
          'connectionState': state,
          'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
        };
        
        final status = MuseStatus.fromMap(map);
        expect(status.connectionState.toString().split('.').last, equals(state));
      }
    });

    test('should default to disconnected for invalid connection state', () {
      final map = {
        'connectionState': 'invalid_state',
        'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
      };
      
      final status = MuseStatus.fromMap(map);
      
      expect(status.connectionState, equals(MuseConnectionState.disconnected));
    });

    test('should serialize connection state correctly', () {
      final status = MuseStatus(
        connectionState: MuseConnectionState.connected,
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
      );
      
      final map = status.toMap();
      
      expect(map['connectionState'], equals('connected'));
    });
  });
}
