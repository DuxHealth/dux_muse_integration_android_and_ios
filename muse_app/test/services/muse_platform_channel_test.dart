import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/services/muse_platform_channel.dart';

void main() {
  group('MusePlatformChannel Preset Management', () {
    late MusePlatformChannel platformChannel;

    setUpAll(() {
      // Initialize Flutter bindings once for all tests
      TestWidgetsFlutterBinding.ensureInitialized();
    });

    setUp(() {
      // Set up method channel handler for testing BEFORE creating platform channel
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_methods'),
        (call) async {
          switch (call.method) {
            case 'getSupportedPresets':
              return [
                {
                  'name': 'PRESET_50',
                  'description': '4 EEG + PPG @ 64 Hz',
                  'supportsEeg': true,
                  'supportsPpg': true,
                  'supportsOptics': false,
                  'supportsThermistor': false,
                },
                {
                  'name': 'PRESET_20',
                  'description': '4 EEG @ 64 Hz',
                  'supportsEeg': true,
                  'supportsPpg': false,
                  'supportsOptics': false,
                  'supportsThermistor': false,
                },
              ];
            case 'getCurrentPreset':
              return 'PRESET_50';
            case 'setPreset':
              return true;
            default:
              return null;
          }
        },
      );

      // Also mock the EventChannel to prevent binding issues
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_events'),
        (call) async => null,
      );

      // Now create the platform channel after bindings are ready
      platformChannel = MusePlatformChannel();
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_methods'),
        null,
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_events'),
        null,
      );
    });

    group('PresetOption', () {
      test('should create PresetOption from map', () {
        final map = {
          'name': 'PRESET_50',
          'description': '4 EEG + PPG @ 64 Hz',
          'supportsEeg': true,
          'supportsPpg': true,
          'supportsOptics': false,
          'supportsThermistor': false,
        };

        final presetOption = PresetOption.fromMap(map);

        expect(presetOption.name, 'PRESET_50');
        expect(presetOption.description, '4 EEG + PPG @ 64 Hz');
        expect(presetOption.supportsEeg, true);
        expect(presetOption.supportsPpg, true);
        expect(presetOption.supportsOptics, false);
        expect(presetOption.supportsThermistor, false);
      });

      test('should handle missing or null values gracefully', () {
        final map = {
          'name': 'PRESET_50',
          // Missing other fields
        };

        final presetOption = PresetOption.fromMap(map);

        expect(presetOption.name, 'PRESET_50');
        expect(presetOption.description, '');
        expect(presetOption.supportsEeg, false);
        expect(presetOption.supportsPpg, false);
        expect(presetOption.supportsOptics, false);
        expect(presetOption.supportsThermistor, false);
      });
    });

    group('getSupportedPresets', () {
      test('should return list of PresetOption objects', () async {
        final presets = await platformChannel.getSupportedPresets('test_device');

        expect(presets, hasLength(2));
        expect(presets[0].name, 'PRESET_50');
        expect(presets[0].supportsPpg, true);
        expect(presets[1].name, 'PRESET_20');
        expect(presets[1].supportsPpg, false);
      });

      test('should return empty list on error', () async {
        // Mock error by throwing PlatformException
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getSupportedPresets') {
              throw PlatformException(
                code: 'TEST_ERROR',
                message: 'Test error for getSupportedPresets',
              );
            }
            return null;
          },
        );

        final presets = await platformChannel.getSupportedPresets('test_device');

        expect(presets, isEmpty);
      });
    });

    group('getCurrentPreset', () {
      test('should return current preset name', () async {
        final currentPreset = await platformChannel.getCurrentPreset('test_device');

        expect(currentPreset, 'PRESET_50');
      });

      test('should return null on error', () async {
        // Mock error by throwing PlatformException
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'getCurrentPreset') {
              throw PlatformException(
                code: 'TEST_ERROR',
                message: 'Test error for getCurrentPreset',
              );
            }
            return null;
          },
        );

        final currentPreset = await platformChannel.getCurrentPreset('test_device');

        expect(currentPreset, isNull);
      });
    });

    group('setPreset', () {
      test('should return true on success', () async {
        final result = await platformChannel.setPreset('test_device', 'PRESET_50');

        expect(result, true);
      });

      test('should return false on error', () async {
        // Mock error by throwing PlatformException
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (call) async {
            if (call.method == 'setPreset') {
              throw PlatformException(
                code: 'TEST_ERROR',
                message: 'Test error for setPreset',
              );
            }
            return null;
          },
        );

        final result = await platformChannel.setPreset('test_device', 'PRESET_50');

        expect(result, false);
      });
    });
  });
}
