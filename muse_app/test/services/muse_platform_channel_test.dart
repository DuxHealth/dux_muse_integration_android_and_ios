import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/services/optics_quality.dart';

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
      });

      test('fnirQualityStream and artifactsStream are accessible', () {
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // Test that both streams are accessible
        expect(platformChannel.artifactsStream, isNotNull);
        expect(platformChannel.fnirQualityStream, isNotNull);
      });

      test('derived optics quality streams are accessible', () {
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();
        
        // Test that the derived optics quality stream getters exist and are accessible
        expect(platformChannel.derivedOpticsQualityStream, isNotNull);
        expect(platformChannel.derivedOpticsQualityStreamFor, isNotNull);
      });
    });

    group('Derived Optics Quality Controls', () {
      test('enableDerivedOpticsQuality works without deviceId', () async {
        // Given
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();

        // When
        final result = await platformChannel.enableDerivedOpticsQuality();

        // Then
        expect(result, isTrue);
      });

      test('enableDerivedOpticsQuality works with deviceId', () async {
        // Given
        const deviceId = 'test_device';
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();

        // When
        final result = await platformChannel.enableDerivedOpticsQuality(deviceId);

        // Then
        expect(result, isTrue);
      });

      test('disableDerivedOpticsQuality works without deviceId', () async {
        // Given
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();

        // When
        final result = await platformChannel.disableDerivedOpticsQuality();

        // Then
        expect(result, isTrue);
      });

      test('disableDerivedOpticsQuality works with deviceId', () async {
        // Given
        const deviceId = 'test_device';
        // Create platform channel instance
        final platformChannel = MusePlatformChannel();

        // When
        final result = await platformChannel.disableDerivedOpticsQuality(deviceId);

        // Then
        expect(result, isTrue);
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
