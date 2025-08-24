import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/muse_device.dart';

void main() {
  group('MuseDevice', () {
    test('should create MuseDevice with required parameters', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
      );
      
      expect(device.id, equals('test-id'));
      expect(device.name, equals('Test Device'));
      expect(device.address, equals('00:11:22:33:44:55'));
      expect(device.isConnected, isFalse);
      expect(device.rssi, equals(0));
      expect(device.model, isNull);
      expect(device.firmwareVersion, isNull);
    });

    test('should create MuseDevice with all parameters', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
        isConnected: true,
        rssi: -50,
        model: 'Muse 2',
        firmwareVersion: '1.0.0',
      );
      
      expect(device.id, equals('test-id'));
      expect(device.name, equals('Test Device'));
      expect(device.address, equals('00:11:22:33:44:55'));
      expect(device.isConnected, isTrue);
      expect(device.rssi, equals(-50));
      expect(device.model, equals('Muse 2'));
      expect(device.firmwareVersion, equals('1.0.0'));
    });

    test('should serialize and deserialize correctly', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
        isConnected: true,
        rssi: -50,
        model: 'Muse 2',
        firmwareVersion: '1.0.0',
      );
      
      final map = device.toMap();
      final deserialized = MuseDevice.fromMap(map);
      
      expect(deserialized.id, equals(device.id));
      expect(deserialized.name, equals(device.name));
      expect(deserialized.address, equals(device.address));
      expect(deserialized.isConnected, equals(device.isConnected));
      expect(deserialized.rssi, equals(device.rssi));
      expect(deserialized.model, equals(device.model));
      expect(deserialized.firmwareVersion, equals(device.firmwareVersion));
    });

    test('should handle missing optional fields in fromMap', () {
      final map = {
        'id': 'test-id',
        'name': 'Test Device',
        'address': '00:11:22:33:44:55',
      };
      
      final device = MuseDevice.fromMap(map);
      
      expect(device.id, equals('test-id'));
      expect(device.name, equals('Test Device'));
      expect(device.address, equals('00:11:22:33:44:55'));
      expect(device.isConnected, isFalse);
      expect(device.rssi, equals(0));
      expect(device.model, isNull);
      expect(device.firmwareVersion, isNull);
    });

    test('should handle null values in fromMap', () {
      final map = {
        'id': 'test-id',
        'name': 'Test Device',
        'address': '00:11:22:33:44:55',
        'isConnected': null,
        'rssi': null,
        'model': null,
        'firmwareVersion': null,
      };
      
      final device = MuseDevice.fromMap(map);
      
      expect(device.id, equals('test-id'));
      expect(device.name, equals('Test Device'));
      expect(device.address, equals('00:11:22:33:44:55'));
      expect(device.isConnected, isFalse);
      expect(device.rssi, equals(0));
      expect(device.model, isNull);
      expect(device.firmwareVersion, isNull);
    });

    test('should provide correct string representation', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
        isConnected: true,
      );
      
      final stringRep = device.toString();
      expect(stringRep, contains('test-id'));
      expect(stringRep, contains('Test Device'));
      expect(stringRep, contains('00:11:22:33:44:55'));
      expect(stringRep, contains('true'));
    });
  });
}
