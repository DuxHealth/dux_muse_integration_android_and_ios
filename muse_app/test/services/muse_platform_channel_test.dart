import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_device.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/muse_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('MusePlatformChannel', () {
    late MusePlatformChannel channel;
    
    setUp(() {
      channel = MusePlatformChannel();
    });

    group('Singleton Pattern', () {
      test('should return same instance', () {
        final instance1 = MusePlatformChannel();
        final instance2 = MusePlatformChannel();
        
        expect(identical(instance1, instance2), isTrue);
      });
    });

    group('MethodChannel Methods', () {
      test('should handle initializeSDK platform exception', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        final result = await channel.initializeSDK();
        expect(result, isFalse);
      });

      test('should handle scanDevices platform exception', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        final result = await channel.scanDevices();
        expect(result, isEmpty);
      });

      test('should handle stopScan platform exception', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        final result = await channel.stopScan();
        expect(result, isFalse);
      });

      test('should handle connectDevice platform exception', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        final result = await channel.connectDevice('test-device-id');
        expect(result, isFalse);
      });

      test('should handle disconnectDevice platform exception', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        final result = await channel.disconnectDevice();
        expect(result, isFalse);
      });

      test('should handle startDataStream platform exception', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        final result = await channel.startDataStream();
        expect(result, isFalse);
      });

      test('should handle stopDataStream platform exception', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        final result = await channel.stopDataStream();
        expect(result, isFalse);
      });
    });

    group('EventChannel Streams', () {
      test('should provide deviceDiscoveryStream', () {
        expect(channel.deviceDiscoveryStream, isA<Stream<MuseDevice>>());
      });

      test('should provide connectionStatusStream', () {
        expect(channel.connectionStatusStream, isA<Stream<MuseStatus>>());
      });

      test('should provide eegDataStream', () {
        expect(channel.eegDataStream, isA<Stream<MuseData>>());
      });

      test('should provide errorEventsStream', () {
        expect(channel.errorEventsStream, isA<Stream<String>>());
      });
    });

    group('Error Handling', () {
      test('should handle all method calls with platform exceptions', () async {
        const methodChannel = MethodChannel('muse_methods');
        methodChannel.setMockMethodCallHandler((call) async {
          throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
        });
        
        // Test all methods return appropriate default values on error
        expect(await channel.initializeSDK(), isFalse);
        expect(await channel.scanDevices(), isEmpty);
        expect(await channel.stopScan(), isFalse);
        expect(await channel.connectDevice('test'), isFalse);
        expect(await channel.disconnectDevice(), isFalse);
        expect(await channel.startDataStream(), isFalse);
        expect(await channel.stopDataStream(), isFalse);
      });
    });
  });
}
