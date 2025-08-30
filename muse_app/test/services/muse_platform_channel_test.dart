import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/services/muse_platform_channel.dart';

void main() {
  group('MusePlatformChannel Quality APIs', () {
    late MusePlatformChannel platformChannel;
    
    setUp(() {
      // Create a new instance for each test
      platformChannel = MusePlatformChannel();
      
      // Initialize Flutter bindings
      TestWidgetsFlutterBinding.ensureInitialized();
    });

    group('Quality Control Methods', () {
      test('startEegQuality calls correct method name', () async {
        // Given
        const deviceId = 'test_device';
        bool methodCalled = false;
        String? capturedMethod;
        Map<String, dynamic>? capturedArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            methodCalled = true;
            capturedMethod = methodCall.method;
            capturedArguments = methodCall.arguments as Map<String, dynamic>?;
            return true;
          },
        );

        // When
        await platformChannel.startEegQuality(deviceId);

        // Then
        expect(methodCalled, isTrue);
        expect(capturedMethod, equals('startEegQuality'));
        expect(capturedArguments, equals({'deviceId': deviceId}));
      });

      test('stopEegQuality calls correct method name', () async {
        // Given
        const deviceId = 'test_device';
        bool methodCalled = false;
        String? capturedMethod;
        Map<String, dynamic>? capturedArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            methodCalled = true;
            capturedMethod = methodCall.method;
            capturedArguments = methodCall.arguments as Map<String, dynamic>?;
            return true;
          },
        );

        // When
        await platformChannel.stopEegQuality(deviceId);

        // Then
        expect(methodCalled, isTrue);
        expect(capturedMethod, equals('stopEegQuality'));
        expect(capturedArguments, equals({'deviceId': deviceId}));
      });

      test('startPpgQuality calls correct method name', () async {
        // Given
        const deviceId = 'test_device';
        bool methodCalled = false;
        String? capturedMethod;
        Map<String, dynamic>? capturedArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            methodCalled = true;
            capturedMethod = methodCall.method;
            capturedArguments = methodCall.arguments as Map<String, dynamic>?;
            return true;
          },
        );

        // When
        await platformChannel.startPpgQuality(deviceId);

        // Then
        expect(methodCalled, isTrue);
        expect(capturedMethod, equals('startPpgQuality'));
        expect(capturedArguments, equals({'deviceId': deviceId}));
      });

      test('startFnirQuality calls correct method name', () async {
        // Given
        const deviceId = 'test_device';
        bool methodCalled = false;
        String? capturedMethod;
        Map<String, dynamic>? capturedArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            methodCalled = true;
            capturedMethod = methodCall.method;
            capturedArguments = methodCall.arguments as Map<String, dynamic>?;
            return true;
          },
        );

        // When
        await platformChannel.startFnirQuality(deviceId);

        // Then
        expect(methodCalled, isTrue);
        expect(capturedMethod, equals('startFnirQuality'));
        expect(capturedArguments, equals({'deviceId': deviceId}));
      });

      test('startArtifacts calls correct method name', () async {
        // Given
        const deviceId = 'test_device';
        bool methodCalled = false;
        String? capturedMethod;
        Map<String, dynamic>? capturedArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            methodCalled = true;
            capturedMethod = methodCall.method;
            capturedArguments = methodCall.arguments as Map<String, dynamic>?;
            return true;
          },
        );

        // When
        await platformChannel.startArtifacts(deviceId);

        // Then
        expect(methodCalled, isTrue);
        expect(capturedMethod, equals('startArtifacts'));
        expect(capturedArguments, equals({'deviceId': deviceId}));
      });

      test('quality methods work without deviceId', () async {
        // Given
        bool methodCalled = false;
        String? capturedMethod;
        Map<String, dynamic>? capturedArguments;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            methodCalled = true;
            capturedMethod = methodCall.method;
            capturedArguments = methodCall.arguments as Map<String, dynamic>?;
            return true;
          },
        );

        // When
        await platformChannel.startEegQuality();

        // Then
        expect(methodCalled, isTrue);
        expect(capturedMethod, equals('startEegQuality'));
        expect(capturedArguments, isNull);
      });
    });

    group('Quality Stream Properties', () {
      test('quality streams are accessible', () {
        // Test that the quality stream getters exist and are accessible
        expect(platformChannel.eegQualityStream, isNotNull);
        expect(platformChannel.ppgQualityStream, isNotNull);
        expect(platformChannel.heartQualityStream, isNotNull);
        expect(platformChannel.artifactsStream, isNotNull);
        expect(platformChannel.fnirQualityStream, isNotNull);
      });

      test('per-device quality stream methods exist', () {
        // Test that the per-device quality stream methods exist
        expect(platformChannel.eegQualityStreamFor, isNotNull);
        expect(platformChannel.ppgQualityStreamFor, isNotNull);
        expect(platformChannel.heartQualityStreamFor, isNotNull);
        expect(platformChannel.artifactsStreamFor, isNotNull);
        expect(platformChannel.fnirQualityStreamFor, isNotNull);
      });

      test('fnirQualityStream aliases to artifactsStream', () {
        // Test that fNIRS quality stream is aliased to artifacts stream
        final artifactsStream = platformChannel.artifactsStream;
        final fnirQualityStream = platformChannel.fnirQualityStream;
        
        // They should be the same stream instance
        expect(identical(artifactsStream, fnirQualityStream), isTrue);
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
