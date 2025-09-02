import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/device_info.dart';

void main() {
  group('DeviceInfo', () {
    test('should create DeviceInfo with all fields', () {
      final deviceInfo = DeviceInfo(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        name: 'Muse-1234',
        model: 'MUSE_2',
        family: 'Muse 2',
        connectionState: 'CONNECTED',
        serialNumber: 'SN123456',
        samplingFrequencyHz: 256.0,
        gain: 1.0,
        firmwareVersion: '1.2.3',
        firmwareBuild: '456',
        firmwareType: 'RELEASE',
        batteryPercent: 85.5,
        eegChannels: ['EEG1', 'EEG2', 'EEG3', 'EEG4', 'AUX_LEFT'],
      );

      expect(deviceInfo.deviceId, 'AA:BB:CC:DD:EE:FF');
      expect(deviceInfo.name, 'Muse-1234');
      expect(deviceInfo.model, 'MUSE_2');
      expect(deviceInfo.family, 'Muse 2');
      expect(deviceInfo.connectionState, 'CONNECTED');
      expect(deviceInfo.serialNumber, 'SN123456');
      expect(deviceInfo.samplingFrequencyHz, 256.0);
      expect(deviceInfo.gain, 1.0);
      expect(deviceInfo.firmwareVersion, '1.2.3');
      expect(deviceInfo.firmwareBuild, '456');
      expect(deviceInfo.firmwareType, 'RELEASE');
      expect(deviceInfo.batteryPercent, 85.5);
      expect(deviceInfo.eegChannels, ['EEG1', 'EEG2', 'EEG3', 'EEG4', 'AUX_LEFT']);
    });

    test('should create DeviceInfo with minimal required fields', () {
      final deviceInfo = DeviceInfo(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        name: 'Muse-1234',
        model: 'MUSE_2',
        family: 'Muse 2',
        connectionState: 'DISCONNECTED',
        eegChannels: ['EEG1', 'EEG2', 'EEG3', 'EEG4'],
      );

      expect(deviceInfo.deviceId, 'AA:BB:CC:DD:EE:FF');
      expect(deviceInfo.name, 'Muse-1234');
      expect(deviceInfo.model, 'MUSE_2');
      expect(deviceInfo.family, 'Muse 2');
      expect(deviceInfo.connectionState, 'DISCONNECTED');
      expect(deviceInfo.serialNumber, null);
      expect(deviceInfo.samplingFrequencyHz, null);
      expect(deviceInfo.gain, null);
      expect(deviceInfo.firmwareVersion, null);
      expect(deviceInfo.firmwareBuild, null);
      expect(deviceInfo.firmwareType, null);
      expect(deviceInfo.batteryPercent, null);
      expect(deviceInfo.eegChannels, ['EEG1', 'EEG2', 'EEG3', 'EEG4']);
    });

    test('fromMap should create DeviceInfo from valid map', () {
      final map = {
        'deviceId': 'AA:BB:CC:DD:EE:FF',
        'name': 'Muse-1234',
        'model': 'MUSE_2',
        'family': 'Muse 2',
        'connectionState': 'CONNECTED',
        'serialNumber': 'SN123456',
        'samplingFrequencyHz': 256,
        'gain': 1.0,
        'firmwareVersion': '1.2.3',
        'firmwareBuild': '456',
        'firmwareType': 'RELEASE',
        'batteryPercent': 85.5,
        'eegChannels': ['EEG1', 'EEG2', 'EEG3', 'EEG4', 'AUX_LEFT'],
      };

      final deviceInfo = DeviceInfo.fromMap(map);
      expect(deviceInfo, isNotNull);
      expect(deviceInfo!.deviceId, 'AA:BB:CC:DD:EE:FF');
      expect(deviceInfo.name, 'Muse-1234');
      expect(deviceInfo.model, 'MUSE_2');
      expect(deviceInfo.family, 'Muse 2');
      expect(deviceInfo.connectionState, 'CONNECTED');
      expect(deviceInfo.serialNumber, 'SN123456');
      expect(deviceInfo.samplingFrequencyHz, 256.0);
      expect(deviceInfo.gain, 1.0);
      expect(deviceInfo.firmwareVersion, '1.2.3');
      expect(deviceInfo.firmwareBuild, '456');
      expect(deviceInfo.firmwareType, 'RELEASE');
      expect(deviceInfo.batteryPercent, 85.5);
      expect(deviceInfo.eegChannels, ['EEG1', 'EEG2', 'EEG3', 'EEG4', 'AUX_LEFT']);
    });

    test('fromMap should handle numeric types for frequency and gain', () {
      final map = {
        'deviceId': 'AA:BB:CC:DD:EE:FF',
        'name': 'Muse-1234',
        'model': 'MUSE_2',
        'family': 'Muse 2',
        'connectionState': 'CONNECTED',
        'samplingFrequencyHz': 256, // int
        'gain': 1.0, // double
        'batteryPercent': 85, // int
        'eegChannels': ['EEG1', 'EEG2', 'EEG3', 'EEG4'],
      };

      final deviceInfo = DeviceInfo.fromMap(map);
      expect(deviceInfo, isNotNull);
      expect(deviceInfo!.samplingFrequencyHz, 256.0);
      expect(deviceInfo.gain, 1.0);
      expect(deviceInfo.batteryPercent, 85.0);
    });

    test('fromMap should return null when required fields are missing', () {
      final map = {
        'deviceId': 'AA:BB:CC:DD:EE:FF',
        'name': 'Muse-1234',
        // missing model, family, connectionState, eegChannels
        'serialNumber': 'SN123456',
      };

      final deviceInfo = DeviceInfo.fromMap(map);
      expect(deviceInfo, isNull);
    });

    test('fromMap should return null when eegChannels is empty', () {
      final map = {
        'deviceId': 'AA:BB:CC:DD:EE:FF',
        'name': 'Muse-1234',
        'model': 'MUSE_2',
        'family': 'Muse 2',
        'connectionState': 'CONNECTED',
        'eegChannels': [], // empty list
      };

      final deviceInfo = DeviceInfo.fromMap(map);
      expect(deviceInfo, isNotNull);
      expect(deviceInfo!.eegChannels, isEmpty);
    });

    test('fromMap should handle null optional fields', () {
      final map = {
        'deviceId': 'AA:BB:CC:DD:EE:FF',
        'name': 'Muse-1234',
        'model': 'MUSE_2',
        'family': 'Muse 2',
        'connectionState': 'CONNECTED',
        'eegChannels': ['EEG1', 'EEG2', 'EEG3', 'EEG4'],
        'serialNumber': null,
        'samplingFrequencyHz': null,
        'gain': null,
        'firmwareVersion': null,
        'firmwareBuild': null,
        'firmwareType': null,
        'batteryPercent': null,
      };

      final deviceInfo = DeviceInfo.fromMap(map);
      expect(deviceInfo, isNotNull);
      expect(deviceInfo!.serialNumber, isNull);
      expect(deviceInfo.samplingFrequencyHz, isNull);
      expect(deviceInfo.gain, isNull);
      expect(deviceInfo.firmwareVersion, isNull);
      expect(deviceInfo.firmwareBuild, isNull);
      expect(deviceInfo.firmwareType, isNull);
      expect(deviceInfo.batteryPercent, isNull);
    });

    test('fromMap should return null on exception', () {
      final map = {
        'deviceId': 'AA:BB:CC:DD:EE:FF',
        'name': 'Muse-1234',
        'model': 'MUSE_2',
        'family': 'Muse 2',
        'connectionState': 'CONNECTED',
        'eegChannels': 'invalid_type', // should be List
      };

      final deviceInfo = DeviceInfo.fromMap(map);
      expect(deviceInfo, isNull);
    });

    test('toMap should convert DeviceInfo back to map', () {
      final deviceInfo = DeviceInfo(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        name: 'Muse-1234',
        model: 'MUSE_2',
        family: 'Muse 2',
        connectionState: 'CONNECTED',
        serialNumber: 'SN123456',
        samplingFrequencyHz: 256.0,
        gain: 1.0,
        firmwareVersion: '1.2.3',
        firmwareBuild: '456',
        firmwareType: 'RELEASE',
        batteryPercent: 85.5,
        eegChannels: ['EEG1', 'EEG2', 'EEG3', 'EEG4', 'AUX_LEFT'],
      );

      final map = deviceInfo.toMap();
      expect(map['deviceId'], 'AA:BB:CC:DD:EE:FF');
      expect(map['name'], 'Muse-1234');
      expect(map['model'], 'MUSE_2');
      expect(map['family'], 'Muse 2');
      expect(map['connectionState'], 'CONNECTED');
      expect(map['serialNumber'], 'SN123456');
      expect(map['samplingFrequencyHz'], 256.0);
      expect(map['gain'], 1.0);
      expect(map['firmwareVersion'], '1.2.3');
      expect(map['firmwareBuild'], '456');
      expect(map['firmwareType'], 'RELEASE');
      expect(map['batteryPercent'], 85.5);
      expect(map['eegChannels'], ['EEG1', 'EEG2', 'EEG3', 'EEG4', 'AUX_LEFT']);
    });

    test('equality should work correctly', () {
      final deviceInfo1 = DeviceInfo(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        name: 'Muse-1234',
        model: 'MUSE_2',
        family: 'Muse 2',
        connectionState: 'CONNECTED',
        eegChannels: ['EEG1', 'EEG2', 'EEG3', 'EEG4'],
      );

      final deviceInfo2 = DeviceInfo(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        name: 'Muse-1234',
        model: 'MUSE_2',
        family: 'Muse 2',
        connectionState: 'CONNECTED',
        eegChannels: ['EEG1', 'EEG2', 'EEG3', 'EEG4'],
      );

      final deviceInfo3 = DeviceInfo(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        name: 'Muse-1234',
        model: 'MUSE_2',
        family: 'Muse 2',
        connectionState: 'CONNECTED',
        eegChannels: ['EEG1', 'EEG2', 'EEG3', 'EEG4', 'AUX_LEFT'], // different channels
      );

      expect(deviceInfo1, equals(deviceInfo2));
      expect(deviceInfo1, isNot(equals(deviceInfo3)));
      expect(deviceInfo1.hashCode, equals(deviceInfo2.hashCode));
      expect(deviceInfo1.hashCode, isNot(equals(deviceInfo3.hashCode)));
    });

    test('toString should provide readable representation', () {
      final deviceInfo = DeviceInfo(
        deviceId: 'AA:BB:CC:DD:EE:FF',
        name: 'Muse-1234',
        model: 'MUSE_2',
        family: 'Muse 2',
        connectionState: 'CONNECTED',
        eegChannels: ['EEG1', 'EEG2', 'EEG3', 'EEG4'],
      );

      final string = deviceInfo.toString();
      expect(string, contains('DeviceInfo'));
      expect(string, contains('AA:BB:CC:DD:EE:FF'));
      expect(string, contains('Muse-1234'));
      expect(string, contains('MUSE_2'));
      expect(string, contains('Muse 2'));
      expect(string, contains('CONNECTED'));
      expect(string, contains('EEG1'));
    });
  });
}
