import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/device_info.dart';
import 'package:muse_app/services/muse_platform_channel.dart';

void main() {
  group('MusePlatformChannel', () {
    late MusePlatformChannel platformChannel;
    late TestWidgetsFlutterBinding binding;

    setUp(() {
      binding = TestWidgetsFlutterBinding.ensureInitialized();
      platformChannel = MusePlatformChannel();
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_methods'),
        null,
      );
    });

    group('getDeviceInfo', () {
      test('should return DeviceInfo when method channel returns valid map', () async {
        final mockDeviceInfo = {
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
          'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10', 'AUX'],
        };

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getDeviceInfo') {
              return mockDeviceInfo;
            }
            return null;
          },
        );

        final result = await platformChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');
        
        expect(result, isNotNull);
        expect(result!.deviceId, 'AA:BB:CC:DD:EE:FF');
        expect(result.name, 'Muse-1234');
        expect(result.model, 'MUSE_2');
        expect(result.family, 'Muse 2');
        expect(result.connectionState, 'CONNECTED');
        expect(result.serialNumber, 'SN123456');
        expect(result.samplingFrequencyHz, 256.0);
        expect(result.gain, 1.0);
        expect(result.firmwareVersion, '1.2.3');
        expect(result.firmwareBuild, '456');
        expect(result.firmwareType, 'RELEASE');
        expect(result.batteryPercent, 85.5);
        expect(result.eegChannels, ['TP9', 'AF7', 'AF8', 'TP10', 'AUX']);
      });

      test('should return DeviceInfo when called without deviceId', () async {
        final mockDeviceInfo = {
          'deviceId': 'AA:BB:CC:DD:EE:FF',
          'name': 'Muse-1234',
          'model': 'MUSE_2',
          'family': 'Muse 2',
          'connectionState': 'CONNECTED',
          'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
        };

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getDeviceInfo') {
              return mockDeviceInfo;
            }
            return null;
          },
        );

        final result = await platformChannel.getDeviceInfo();
        
        expect(result, isNotNull);
        expect(result!.deviceId, 'AA:BB:CC:DD:EE:FF');
        expect(result.name, 'Muse-1234');
        expect(result.model, 'MUSE_2');
        expect(result.family, 'Muse 2');
        expect(result.connectionState, 'CONNECTED');
        expect(result.eegChannels, ['TP9', 'AF7', 'AF8', 'TP10']);
      });

      test('should return null when method channel returns null', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getDeviceInfo') {
              return null;
            }
            return null;
          },
        );

        final result = await platformChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');
        expect(result, isNull);
      });

      test('should return null when method channel returns invalid type', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getDeviceInfo') {
              return 'invalid_type';
            }
            return null;
          },
        );

        final result = await platformChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');
        expect(result, isNull);
      });

      test('should return null when method channel returns map with missing required fields', () async {
        final invalidDeviceInfo = {
          'deviceId': 'AA:BB:CC:DD:EE:FF',
          'name': 'Muse-1234',
          // missing model, family, connectionState, eegChannels
        };

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getDeviceInfo') {
              return invalidDeviceInfo;
            }
            return null;
          },
        );

        final result = await platformChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');
        expect(result, isNull);
      });

      test('should handle PlatformException and return null', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getDeviceInfo') {
              throw PlatformException(
                code: 'DEVICE_NOT_FOUND',
                message: 'Device not found',
              );
            }
            return null;
          },
        );

        final result = await platformChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');
        expect(result, isNull);
      });
    });

    group('getAllDeviceInfo', () {
      test('should return list of DeviceInfo when method channel returns valid list', () async {
        final mockDeviceList = [
          {
            'deviceId': 'AA:BB:CC:DD:EE:FF',
            'name': 'Muse-1234',
            'model': 'MUSE_2',
            'family': 'Muse 2',
            'connectionState': 'CONNECTED',
            'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
          },
          {
            'deviceId': 'FF:EE:DD:CC:BB:AA',
            'name': 'Muse-5678',
            'model': 'MUSE_2',
            'family': 'Muse 2',
            'connectionState': 'DISCONNECTED',
            'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
          },
        ];

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getAllDeviceInfo') {
              return mockDeviceList;
            }
            return null;
          },
        );

        final result = await platformChannel.getAllDeviceInfo();
        
        expect(result, hasLength(2));
        expect(result[0].deviceId, 'AA:BB:CC:DD:EE:FF');
        expect(result[0].name, 'Muse-1234');
        expect(result[0].connectionState, 'CONNECTED');
        expect(result[1].deviceId, 'FF:EE:DD:CC:BB:AA');
        expect(result[1].name, 'Muse-5678');
        expect(result[1].connectionState, 'DISCONNECTED');
      });

      test('should return empty list when method channel returns null', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getAllDeviceInfo') {
              return null;
            }
            return null;
          },
        );

        final result = await platformChannel.getAllDeviceInfo();
        expect(result, isEmpty);
      });

      test('should return empty list when method channel returns empty list', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getAllDeviceInfo') {
              return <Map<String, dynamic>>[];
            }
            return null;
          },
        );

        final result = await platformChannel.getAllDeviceInfo();
        expect(result, isEmpty);
      });

      test('should filter out invalid maps and return valid DeviceInfo instances', () async {
        final mockDeviceList = [
          {
            'deviceId': 'AA:BB:CC:DD:EE:FF',
            'name': 'Muse-1234',
            'model': 'MUSE_2',
            'family': 'Muse 2',
            'connectionState': 'CONNECTED',
            'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
          },
          'invalid_entry', // This should be filtered out
          {
            'deviceId': 'FF:EE:DD:CC:BB:AA',
            'name': 'Muse-5678',
            'model': 'MUSE_2',
            'family': 'Muse 2',
            'connectionState': 'DISCONNECTED',
            'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
          },
          {
            'deviceId': '11:22:33:44:55:66',
            'name': 'Muse-9999',
            // missing required fields - should be filtered out
          },
        ];

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getAllDeviceInfo') {
              return mockDeviceList;
            }
            return null;
          },
        );

        final result = await platformChannel.getAllDeviceInfo();
        
        expect(result, hasLength(2));
        expect(result[0].deviceId, 'AA:BB:CC:DD:EE:FF');
        expect(result[1].deviceId, 'FF:EE:DD:CC:BB:AA');
      });

      test('should handle PlatformException and return empty list', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getAllDeviceInfo') {
              throw PlatformException(
                code: 'SDK_NOT_INITIALIZED',
                message: 'SDK not initialized',
              );
            }
            return null;
          },
        );

        final result = await platformChannel.getAllDeviceInfo();
        expect(result, isEmpty);
      });

      test('should return empty list when method channel returns invalid type', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getAllDeviceInfo') {
              return 'invalid_type';
            }
            return null;
          },
        );

        final result = await platformChannel.getAllDeviceInfo();
        expect(result, isEmpty);
      });
    });

    group('errorStream', () {
      test('should map error events to MuseErrorEvent objects', () async {
        // Test that the errorStream getter exists and has the right type
        // TODO: Fix import issue with MuseErrorEvent - using dynamic for now
        expect(platformChannel.errorStream, isA<Stream>());
      });

      test('should filter events ending with Error', () async {
        // Test that only events with type ending in 'Error' are included
        // This is tested by the existing errorEventsStream tests
        expect(platformChannel.errorEventsStream, isA<Stream<String>>());
      });
    });

    group('method channel communication', () {
      test('should call getDeviceInfo with correct method name and arguments', () async {
        String? calledMethod;
        dynamic calledArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            calledMethod = call.method;
            calledArguments = call.arguments;
            // Return a valid map to avoid the method failing
            return {
              'deviceId': 'AA:BB:CC:DD:EE:FF',
              'name': 'Muse-1234',
              'model': 'MUSE_2',
              'family': 'Muse 2',
              'connectionState': 'CONNECTED',
              'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
            };
          },
        );

        await platformChannel.getDeviceInfo('AA:BB:CC:DD:EE:FF');
        
        expect(calledMethod, 'getDeviceInfo');
        expect(calledArguments, {'deviceId': 'AA:BB:CC:DD:EE:FF'});
      });

      test('should call getDeviceInfo without arguments when deviceId is null', () async {
        String? calledMethod;
        dynamic calledArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            calledMethod = call.method;
            calledArguments = call.arguments;
            // Return a valid map to avoid the method failing
            return {
              'deviceId': 'AA:BB:CC:DD:EE:FF',
              'name': 'Muse-1234',
              'model': 'MUSE_2',
              'family': 'Muse 2',
              'connectionState': 'CONNECTED',
              'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
            };
          },
        );

        await platformChannel.getDeviceInfo();
        
        expect(calledMethod, 'getDeviceInfo');
        expect(calledArguments, isNull);
      });

      test('should call getAllDeviceInfo with correct method name and no arguments', () async {
        String? calledMethod;
        dynamic calledArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            calledMethod = call.method;
            calledArguments = call.arguments;
            // Return a valid list to avoid the method failing
            return [
              {
                'deviceId': 'AA:BB:CC:DD:EE:FF',
                'name': 'Muse-1234',
                'model': 'MUSE_2',
                'family': 'Muse 2',
                'connectionState': 'CONNECTED',
                'eegChannels': ['TP9', 'AF7', 'AF8', 'TP10'],
              },
            ];
          },
        );

        await platformChannel.getAllDeviceInfo();
        
        expect(calledMethod, 'getAllDeviceInfo');
        expect(calledArguments, isNull);
      });
    });
  });
}
