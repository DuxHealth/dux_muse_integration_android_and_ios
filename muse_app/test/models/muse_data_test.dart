import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/muse_data.dart';

void main() {
  group('MuseData', () {
    test('should create MuseData with required parameters', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
      );
      
      expect(data.timestamp, equals(DateTime(2024, 1, 1, 12, 0, 0)));
      expect(data.eegData, equals([1.0, 2.0, 3.0, 4.0]));
      expect(data.accelerometerData, isNull);
      expect(data.batteryLevel, isNull);
      expect(data.isArtifact, isFalse);
    });

    test('should create MuseData with all parameters', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
        accelerometerData: [0.1, 0.2, 0.3],
        batteryLevel: 0.85,
        isArtifact: true,
      );
      
      expect(data.timestamp, equals(DateTime(2024, 1, 1, 12, 0, 0)));
      expect(data.eegData, equals([1.0, 2.0, 3.0, 4.0]));
      expect(data.accelerometerData, equals([0.1, 0.2, 0.3]));
      expect(data.batteryLevel, equals(0.85));
      expect(data.isArtifact, isTrue);
    });

    test('should serialize and deserialize correctly', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
        accelerometerData: [0.1, 0.2, 0.3],
        batteryLevel: 0.85,
        isArtifact: true,
      );
      
      final map = data.toMap();
      final deserialized = MuseData.fromMap(map);
      
      expect(deserialized.timestamp, equals(data.timestamp));
      expect(deserialized.eegData, equals(data.eegData));
      expect(deserialized.accelerometerData, equals(data.accelerometerData));
      expect(deserialized.batteryLevel, equals(data.batteryLevel));
      expect(deserialized.isArtifact, equals(data.isArtifact));
    });

    test('should handle missing optional fields in fromMap', () {
      final map = {
        'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
        'eegData': [1.0, 2.0, 3.0, 4.0],
      };
      
      final data = MuseData.fromMap(map);
      
      expect(data.timestamp, equals(DateTime(2024, 1, 1, 12, 0, 0)));
      expect(data.eegData, equals([1.0, 2.0, 3.0, 4.0]));
      expect(data.accelerometerData, isNull);
      expect(data.batteryLevel, isNull);
      expect(data.isArtifact, isFalse);
    });

    test('should handle null values in fromMap', () {
      final map = {
        'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
        'eegData': [1.0, 2.0, 3.0, 4.0],
        'accelerometerData': null,
        'batteryLevel': null,
        'isArtifact': null,
      };
      
      final data = MuseData.fromMap(map);
      
      expect(data.timestamp, equals(DateTime(2024, 1, 1, 12, 0, 0)));
      expect(data.eegData, equals([1.0, 2.0, 3.0, 4.0]));
      expect(data.accelerometerData, isNull);
      expect(data.batteryLevel, isNull);
      expect(data.isArtifact, isFalse);
    });

    test('should handle empty eegData in fromMap', () {
      final map = {
        'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
        'eegData': [],
      };
      
      final data = MuseData.fromMap(map);
      
      expect(data.eegData, isEmpty);
    });

    test('should handle missing timestamp in fromMap', () {
      final map = {
        'eegData': [1.0, 2.0, 3.0, 4.0],
      };
      
      final data = MuseData.fromMap(map);
      
      expect(data.timestamp, equals(DateTime.fromMillisecondsSinceEpoch(0)));
    });

    test('should handle battery level as int in fromMap', () {
      final map = {
        'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
        'eegData': [1.0, 2.0, 3.0, 4.0],
        'batteryLevel': 85,
      };
      
      final data = MuseData.fromMap(map);
      
      expect(data.batteryLevel, equals(85.0));
    });

    test('should get eegDataList from channels map (EEG only)', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        channels: {
          'EEG1': 1.0,
          'EEG2': 2.0,
          'EEG3': 3.0,
          'EEG4': 4.0,
          'AUX_LEFT': 5.0,
          'AUX_RIGHT': 6.0,
        },
      );
      
      expect(data.eegDataList, equals([1.0, 2.0, 3.0, 4.0])); // Only EEG channels
    });

    test('should get allChannelsList from channels map (EEG + AUX)', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        channels: {
          'EEG1': 1.0,
          'EEG2': 2.0,
          'EEG3': 3.0,
          'EEG4': 4.0,
          'AUX_LEFT': 5.0,
          'AUX_RIGHT': 6.0,
        },
      );
      
      expect(data.allChannelsList, equals([1.0, 2.0, 3.0, 4.0, 5.0, 6.0])); // EEG + AUX channels
    });

    test('should get eegDataList from legacy eegData', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
      );
      
      expect(data.eegDataList, equals([1.0, 2.0, 3.0, 4.0]));
    });

    test('should get allChannelsList from legacy eegData (EEG only)', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
      );
      
      expect(data.allChannelsList, equals([1.0, 2.0, 3.0, 4.0])); // Same as eegData when no channels map
    });

    test('should handle missing AUX channels in allChannelsList', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        channels: {
          'EEG1': 1.0,
          'EEG2': 2.0,
          'EEG3': 3.0,
          'EEG4': 4.0,
          // AUX channels missing
        },
      );
      
      expect(data.allChannelsList, equals([1.0, 2.0, 3.0, 4.0])); // Only EEG channels, no AUX channels present
    });

    test('should return empty AUX channels map when no AUX channels', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        channels: {
          'EEG1': 1.0,
          'EEG2': 2.0,
          'EEG3': 3.0,
          'EEG4': 4.0,
        },
      );
      
      expect(data.auxChannels, equals({}));
    });
  });
}
