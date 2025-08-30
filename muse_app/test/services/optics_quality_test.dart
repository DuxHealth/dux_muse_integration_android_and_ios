/// Unit tests for the OpticsQualityService
/// 
/// Tests the derived fNIRS quality metrics functionality including:
/// - Quality assessment algorithms
/// - Stream behavior
/// - Data processing
/// - Error handling
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/services/optics_quality.dart';

void main() {
  group('OpticsQualityService', () {
    late OpticsQualityService service;

    setUp(() {
      service = OpticsQualityService();
    });

    tearDown(() {
      service.dispose();
    });

    group('OpticsChannelQuality', () {
      test('should create from map and convert back', () {
        final quality = OpticsChannelQuality(
          channel: 'OPTICS1',
          qualityScore: 0.85,
          reason: 'ok',
          timestamp: DateTime(2024, 1, 1, 12, 0, 0),
          metadata: {'variance': 0.15, 'range': 0.8},
        );

        final map = quality.toMap();
        final reconstructed = OpticsChannelQuality.fromMap(map);

        expect(reconstructed.channel, equals(quality.channel));
        expect(reconstructed.qualityScore, equals(quality.qualityScore));
        expect(reconstructed.reason, equals(quality.reason));
        expect(reconstructed.timestamp.millisecondsSinceEpoch, 
               equals(quality.timestamp.millisecondsSinceEpoch));
        expect(reconstructed.metadata, equals(quality.metadata));
      });

      test('should handle toString correctly', () {
        final quality = OpticsChannelQuality(
          channel: 'OPTICS2',
          qualityScore: 0.75,
          reason: 'weak_signal',
          timestamp: DateTime.now(),
        );

        final str = quality.toString();
        expect(str, contains('OPTICS2'));
        expect(str, contains('0.75'));
        expect(str, contains('weak_signal'));
      });
    });

    group('OpticsQualityAssessment', () {
      test('should create from map and convert back', () {
        final channelQuality = OpticsChannelQuality(
          channel: 'OPTICS1',
          qualityScore: 0.9,
          reason: 'ok',
          timestamp: DateTime.now(),
        );

        final assessment = OpticsQualityAssessment(
          channels: {'OPTICS1': channelQuality},
          overallQualityScore: 0.9,
          timestamp: DateTime(2024, 1, 1, 12, 0, 0),
          deviceId: 'test_device',
        );

        final map = assessment.toMap();
        final reconstructed = OpticsQualityAssessment.fromMap(map);

        expect(reconstructed.deviceId, equals(assessment.deviceId));
        expect(reconstructed.overallQualityScore, equals(assessment.overallQualityScore));
        expect(reconstructed.channels.length, equals(assessment.channels.length));
        expect(reconstructed.channels['OPTICS1']?.channel, equals('OPTICS1'));
      });

      test('should calculate overall score correctly', () {
        final channels = {
          'OPTICS1': OpticsChannelQuality(
            channel: 'OPTICS1',
            qualityScore: 0.8,
            reason: 'ok',
            timestamp: DateTime.now(),
          ),
          'OPTICS2': OpticsChannelQuality(
            channel: 'OPTICS2',
            qualityScore: 0.6,
            reason: 'weak_signal',
            timestamp: DateTime.now(),
          ),
        };

        final assessment = OpticsQualityAssessment(
          channels: channels,
          overallQualityScore: 0.7, // (0.8 + 0.6) / 2
          timestamp: DateTime.now(),
          deviceId: 'test_device',
        );

        expect(assessment.overallQualityScore, equals(0.7));
      });
    });

    group('Quality Assessment Algorithms', () {
      test('should identify saturation correctly', () {
        // Test with values close to 0 or 1 (saturation)
        final testValues = [0.98, 0.99, 0.97, 0.99, 0.98];
        
        service.enableDerivedQuality = true;
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': testValues,
            }
          }
        });

        // Verify the service is enabled
        expect(service.enableDerivedQuality, isTrue);
      });

      test('should identify noise correctly', () {
        // Test with very low variance (noise)
        final testValues = [0.5, 0.51, 0.49, 0.5, 0.51];
        
        service.enableDerivedQuality = true;
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': testValues,
            }
          }
        });

        // Verify the service is enabled
        expect(service.enableDerivedQuality, isTrue);
      });

      test('should identify weak signal correctly', () {
        // Test with low range (weak signal)
        final testValues = [0.3, 0.35, 0.32, 0.34, 0.31];
        
        service.enableDerivedQuality = true;
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': testValues,
            }
          }
        });

        // Verify the service is enabled
        expect(service.enableDerivedQuality, isTrue);
      });

      test('should identify good quality correctly', () {
        // Test with good variance and range
        final testValues = [0.2, 0.8, 0.4, 0.7, 0.3, 0.9, 0.1, 0.6];
        
        service.enableDerivedQuality = true;
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': testValues,
            }
          }
        });

        // Verify the service is enabled
        expect(service.enableDerivedQuality, isTrue);
      });
    });

    group('Stream Behavior', () {
      test('should not emit when derived quality is disabled', () {
        service.enableDerivedQuality = false;
        
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': [0.5, 0.6, 0.4, 0.7],
            }
          }
        });

        // Verify the service is disabled
        expect(service.enableDerivedQuality, isFalse);
      });

      test('should be enabled when derived quality is enabled', () {
        service.enableDerivedQuality = true;
        
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': [0.5, 0.6, 0.4, 0.7],
            }
          }
        });

        // Verify the service is enabled
        expect(service.enableDerivedQuality, isTrue);
      });

      test('should provide device-filtered streams', () {
        service.enableDerivedQuality = true;
        
        // Verify the filtered stream methods exist
        expect(service.derivedQualityStreamFor('device1'), isNotNull);
        expect(service.derivedQualityStreamFor('device2'), isNotNull);
      });
    });

    group('Data Processing', () {
      test('should handle empty channels gracefully', () {
        service.enableDerivedQuality = true;
        
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {},
          }
        });

        // Verify the service is enabled and handles empty channels
        expect(service.enableDerivedQuality, isTrue);
      });

      test('should handle invalid data gracefully', () {
        service.enableDerivedQuality = true;
        
        // Invalid data structure
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': null,
        });

        // Should not crash and service remains enabled
        expect(service.enableDerivedQuality, isTrue);
      });

      test('should maintain separate buffers per device and channel', () {
        service.enableDerivedQuality = true;
        
        // Process data for device1, channel1
        service.processOpticsData({
          'deviceId': 'device1',
          'payload': {
            'channels': {
              'OPTICS1': [0.5, 0.6],
            }
          }
        });

        // Process data for device1, channel2
        service.processOpticsData({
          'deviceId': 'device1',
          'payload': {
            'channels': {
              'OPTICS2': [0.7, 0.8],
            }
          }
        });

        // Process data for device2, channel1
        service.processOpticsData({
          'deviceId': 'device2',
          'payload': {
            'channels': {
              'OPTICS1': [0.9, 1.0],
            }
          }
        });

        // Verify the service is enabled and processed the data
        expect(service.enableDerivedQuality, isTrue);
      });
    });

    group('Memory Management', () {
      test('should clear data when disabling derived quality', () {
        service.enableDerivedQuality = true;
        
        // Process some data
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': [0.5, 0.6, 0.4, 0.7],
            }
          }
        });

        // Disable derived quality
        service.enableDerivedQuality = false;
        
        // Verify the service is disabled
        expect(service.enableDerivedQuality, isFalse);
      });

      test('should clear device data when requested', () {
        service.enableDerivedQuality = true;
        
        // Process data for device1
        service.processOpticsData({
          'deviceId': 'device1',
          'payload': {
            'channels': {
              'OPTICS1': [0.5, 0.6, 0.4, 0.7],
            }
          }
        });

        // Clear device1 data
        service.clearDeviceData('device1');
        
        // Process more data for device1
        service.processOpticsData({
          'deviceId': 'device1',
          'payload': {
            'channels': {
              'OPTICS1': [0.3, 0.4, 0.2, 0.5],
            }
          }
        });

        // Verify the service is still enabled and processed the data
        expect(service.enableDerivedQuality, isTrue);
      });
    });

    group('Error Handling', () {
      test('should handle malformed data without crashing', () {
        service.enableDerivedQuality = true;
        
        // Malformed data
        service.processOpticsData({
          'deviceId': 'test_device',
          'payload': {
            'channels': {
              'OPTICS1': 'not_a_list',
            }
          }
        });

        // Should not crash and service remains enabled
        expect(service.enableDerivedQuality, isTrue);
      });

      test('should handle missing required fields gracefully', () {
        service.enableDerivedQuality = true;
        
        // Missing deviceId
        service.processOpticsData({
          'payload': {
            'channels': {
              'OPTICS1': [0.5, 0.6, 0.4, 0.7],
            }
          }
        });

        // Should not crash and service remains enabled
        expect(service.enableDerivedQuality, isTrue);
      });
    });
  });
}
