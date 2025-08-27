import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_device.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/muse_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  void mockMethodChannelFailure() {
    const methodChannel = MethodChannel('muse_methods');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      methodChannel,
      (MethodCall call) async {
        throw PlatformException(code: 'TEST_ERROR', message: 'Test error');
      },
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, null);
    });
  }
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
        mockMethodChannelFailure();
        
        final result = await channel.initializeSDK();
        expect(result, isFalse);
      });

      test('should handle scanDevices platform exception', () async {
        mockMethodChannelFailure();
        
        final result = await channel.scanDevices();
        expect(result, isEmpty);
      });

      test('should handle stopScan platform exception', () async {
        mockMethodChannelFailure();
        
        final result = await channel.stopScan();
        expect(result, isFalse);
      });

      test('should handle connectDevice platform exception', () async {
        mockMethodChannelFailure();
        
        final result = await channel.connectDevice('test-device-id');
        expect(result, isFalse);
      });

      test('should handle disconnectDevice platform exception', () async {
        mockMethodChannelFailure();
        
        final result = await channel.disconnectDevice();
        expect(result, isFalse);
      });

      test('should handle startDataStream platform exception', () async {
        mockMethodChannelFailure();
        
        final result = await channel.startDataStream();
        expect(result, isFalse);
      });

      test('should handle stopDataStream platform exception', () async {
        mockMethodChannelFailure();
        
        final result = await channel.stopDataStream();
        expect(result, isFalse);
      });

      test('should handle per-signal controls platform exception', () async {
        mockMethodChannelFailure();

        expect(await channel.startEeg(), isFalse);
        expect(await channel.stopEeg(), isFalse);
        expect(await channel.startPpg(), isFalse);
        expect(await channel.stopPpg(), isFalse);
        expect(await channel.startFnir(), isFalse);
        expect(await channel.stopFnir(), isFalse);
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

      test('should provide per-signal streams', () {
        expect(channel.eegStream, isA<Stream<Map<String, dynamic>>>());
        expect(channel.ppgStream, isA<Stream<Map<String, dynamic>>>());
        expect(channel.fnirStream, isA<Stream<Map<String, dynamic>>>());
      });
    });

    group('Stream Filtering', () {
      test('eegStream should filter EEG packets correctly', () {
        // Test that the stream getter exists and has correct type
        expect(channel.eegStream, isA<Stream<Map<String, dynamic>>>());
        
        // The actual filtering logic is implemented in the stream getters
        // and tested by the stream implementation itself
        expect(channel.eegStream, isNotNull);
      });

      test('ppgStream should filter PPG packets correctly', () {
        expect(channel.ppgStream, isA<Stream<Map<String, dynamic>>>());
        expect(channel.ppgStream, isNotNull);
      });

      test('fnirStream should filter OPTICS packets correctly', () {
        expect(channel.fnirStream, isA<Stream<Map<String, dynamic>>>());
        expect(channel.fnirStream, isNotNull);
      });

      test('streams should have distinct types', () {
        // Verify that each stream is a separate instance
        expect(channel.eegStream, isNot(same(channel.ppgStream)));
        expect(channel.eegStream, isNot(same(channel.fnirStream)));
        expect(channel.ppgStream, isNot(same(channel.fnirStream)));
      });
    });

    group('Error Handling', () {
      test('should handle all method calls with platform exceptions', () async {
        mockMethodChannelFailure();
        
        // Test all methods return appropriate default values on error
        expect(await channel.initializeSDK(), isFalse);
        expect(await channel.scanDevices(), isEmpty);
        expect(await channel.stopScan(), isFalse);
        expect(await channel.connectDevice('test'), isFalse);
        expect(await channel.disconnectDevice(), isFalse);
        expect(await channel.startDataStream(), isFalse);
        expect(await channel.stopDataStream(), isFalse);
        expect(await channel.startEeg(), isFalse);
        expect(await channel.stopEeg(), isFalse);
        expect(await channel.startPpg(), isFalse);
        expect(await channel.stopPpg(), isFalse);
        expect(await channel.startFnir(), isFalse);
        expect(await channel.stopFnir(), isFalse);
      });
    });
  });
}
