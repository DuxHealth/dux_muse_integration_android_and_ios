import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/services/muse_platform_channel.dart';


void main() {
  group('MusePlatformChannel Quality APIs', () {
    setUp(() {
      // Initialize Flutter bindings first
      TestWidgetsFlutterBinding.ensureInitialized();
    });

    group('Quality Control Methods', () {
      test('startEegQuality method exists and is callable', () async {
        // Given
        const deviceId = 'test_device';
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            // Verify the method name is correct
            expect(methodCall.method, equals('startEegQuality'));
            // Verify the arguments are correct
            expect(methodCall.arguments, equals({'deviceId': deviceId}));
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.startEegQuality(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('stopEegQuality method exists and is callable', () async {
        // Given
        const deviceId = 'test_device';
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('stopEegQuality'));
            expect(methodCall.arguments, equals({'deviceId': deviceId}));
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.stopEegQuality(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('startPpgQuality method exists and is callable', () async {
        // Given
        const deviceId = 'test_device';
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('startPpgQuality'));
            expect(methodCall.arguments, equals({'deviceId': deviceId}));
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.startPpgQuality(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('startFnirQuality method exists and is callable', () async {
        // Given
        const deviceId = 'test_device';
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('startFnirQuality'));
            expect(methodCall.arguments, equals({'deviceId': deviceId}));
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.startFnirQuality(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('startArtifacts method exists and is callable', () async {
        // Given
        const deviceId = 'test_device';
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('startArtifacts'));
            expect(methodCall.arguments, equals({'deviceId': deviceId}));
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.startArtifacts(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('quality methods work without deviceId', () async {
        // Given
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('startEegQuality'));
            expect(methodCall.arguments, isNull);
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.startEegQuality();

        // Then
        expect(result, isTrue);
      });

      test('startQuantization method exists and is callable', () async {
        // Given
        const deviceId = 'test_device';
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('startQuantization'));
            expect(methodCall.arguments, equals({'deviceId': deviceId}));
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.startQuantization(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('stopQuantization method exists and is callable', () async {
        // Given
        const deviceId = 'test_device';
        
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('stopQuantization'));
            expect(methodCall.arguments, equals({'deviceId': deviceId}));
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.stopQuantization(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('startQuantization method works without deviceId', () async {
        // Given
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('startQuantization'));
            expect(methodCall.arguments, isNull);
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.startQuantization();

        // Then
        expect(result, isTrue);
      });

      test('stopQuantization method works without deviceId', () async {
        // Given
        // Mock the MethodChannel
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            expect(methodCall.method, equals('stopQuantization'));
            expect(methodCall.arguments, isNull);
            return true;
          },
        );

        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // When
        final result = await platformChannel.stopQuantization();

        // Then
        expect(result, isTrue);
      });
    });

    group('Quality Stream Properties', () {
      test('quality streams are accessible', () {
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // Test that the quality stream getters exist and are accessible
        expect(platformChannel.eegQualityStream, isNotNull);
        expect(platformChannel.ppgQualityStream, isNotNull);
        expect(platformChannel.heartQualityStream, isNotNull);
        expect(platformChannel.artifactsStream, isNotNull);
        expect(platformChannel.fnirQualityStream, isNotNull);
        expect(platformChannel.quantizationStream, isNotNull);
      });

      test('per-device quality stream methods exist', () {
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // Test that the per-device quality stream methods exist
        expect(platformChannel.eegQualityStreamFor, isNotNull);
        expect(platformChannel.ppgQualityStreamFor, isNotNull);
        expect(platformChannel.heartQualityStreamFor, isNotNull);
        expect(platformChannel.artifactsStreamFor, isNotNull);
        expect(platformChannel.fnirQualityStreamFor, isNotNull);
        expect(platformChannel.quantizationStreamFor, isNotNull);
      });

      test('fnirQualityStream and artifactsStream are accessible', () {
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // Test that both streams are accessible
        expect(platformChannel.artifactsStream, isNotNull);
        expect(platformChannel.fnirQualityStream, isNotNull);
      });

      test('quantizationStream is accessible and returns correct type', () {
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // Test that the quantization stream is accessible
        expect(platformChannel.quantizationStream, isNotNull);
        expect(platformChannel.quantizationStream, isA<Stream<Map<String, dynamic>>>());
      });

      test('quantizationStreamFor method works with deviceId', () {
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // Test that the per-device quantization stream method works
        const deviceId = 'test_device';
        final stream = platformChannel.quantizationStreamFor(deviceId);
        
        expect(stream, isNotNull);
        expect(stream, isA<Stream<Map<String, dynamic>>>());
      });

    });



    tearDown(() {
      // Clean up after each test
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_methods'),
        null,
      );
    });
  });
}
