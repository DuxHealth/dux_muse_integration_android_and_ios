import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/muse_device.dart';

void main() {
  group('MuseDevice', () {
    test('should create MuseDevice with required parameters', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
        isConnected: false,
        connectionState: 'disconnected',
        rssi: 0,
        model: '',
        firmwareVersion: '',
        batteryLevel: 0,
        lastSeen: 0,
        isPaired: false,
      );
      
      expect(device.id, equals('test-id'));
      expect(device.name, equals('Test Device'));
      expect(device.address, equals('00:11:22:33:44:55'));
      expect(device.isConnected, isFalse);
      expect(device.connectionState, equals('disconnected'));
      expect(device.rssi, equals(0));
      expect(device.model, equals(''));
      expect(device.firmwareVersion, equals(''));
    });

    test('should create MuseDevice with all parameters', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
        isConnected: true,
        connectionState: 'connected',
        rssi: -50,
        model: 'Muse 2',
        firmwareVersion: '1.0.0',
        batteryLevel: 85,
        lastSeen: 1234567890,
        isPaired: true,
      );
      
      expect(device.id, equals('test-id'));
      expect(device.name, equals('Test Device'));
      expect(device.address, equals('00:11:22:33:44:55'));
      expect(device.isConnected, isTrue);
      expect(device.connectionState, equals('connected'));
      expect(device.rssi, equals(-50));
      expect(device.model, equals('Muse 2'));
      expect(device.firmwareVersion, equals('1.0.0'));
      expect(device.batteryLevel, equals(85));
      expect(device.lastSeen, equals(1234567890));
      expect(device.isPaired, isTrue);
    });

    test('should serialize and deserialize correctly', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
        isConnected: true,
        connectionState: 'connected',
        rssi: -50,
        model: 'Muse 2',
        firmwareVersion: '1.0.0',
        batteryLevel: 85,
        lastSeen: 1234567890,
        isPaired: true,
      );
      
      final map = device.toMap();
      final deserialized = MuseDevice.fromMap(map);
      
      expect(deserialized.id, equals(device.id));
      expect(deserialized.name, equals(device.name));
      expect(deserialized.address, equals(device.address));
      expect(deserialized.isConnected, equals(device.isConnected));
      expect(deserialized.connectionState, equals(device.connectionState));
      expect(deserialized.rssi, equals(device.rssi));
      expect(deserialized.model, equals(device.model));
      expect(deserialized.firmwareVersion, equals(device.firmwareVersion));
      expect(deserialized.batteryLevel, equals(device.batteryLevel));
      expect(deserialized.lastSeen, equals(device.lastSeen));
      expect(deserialized.isPaired, equals(device.isPaired));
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
      expect(device.connectionState, equals(''));
      expect(device.rssi, equals(0));
      expect(device.model, equals(''));
      expect(device.firmwareVersion, equals(''));
      expect(device.batteryLevel, equals(0));
      expect(device.lastSeen, equals(0));
      expect(device.isPaired, isFalse);
    });

    test('should handle null values in fromMap', () {
      final map = {
        'id': 'test-id',
        'name': 'Test Device',
        'address': '00:11:22:33:44:55',
        'isConnected': null,
        'connectionState': null,
        'rssi': null,
        'model': null,
        'firmwareVersion': null,
        'batteryLevel': null,
        'lastSeen': null,
        'isPaired': null,
      };
      
      final device = MuseDevice.fromMap(map);
      
      expect(device.id, equals('test-id'));
      expect(device.name, equals('Test Device'));
      expect(device.address, equals('00:11:22:33:44:55'));
      expect(device.isConnected, isFalse);
      expect(device.connectionState, equals(''));
      expect(device.rssi, equals(0));
      expect(device.model, equals(''));
      expect(device.firmwareVersion, equals(''));
      expect(device.batteryLevel, equals(0));
      expect(device.lastSeen, equals(0));
      expect(device.isPaired, isFalse);
    });

    test('should provide correct string representation', () {
      final device = MuseDevice(
        id: 'test-id',
        name: 'Test Device',
        address: '00:11:22:33:44:55',
        isConnected: true,
        connectionState: 'connected',
        rssi: -50,
        model: 'Muse 2',
        firmwareVersion: '1.0.0',
        batteryLevel: 85,
        lastSeen: 1234567890,
        isPaired: true,
      );
      
      final stringRep = device.toString();
      expect(stringRep, contains('test-id'));
      expect(stringRep, contains('Test Device'));
      expect(stringRep, contains('00:11:22:33:44:55'));
      expect(stringRep, contains('true'));
      expect(stringRep, contains('connected'));
    });
  });
}
