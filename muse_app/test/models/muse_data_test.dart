import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/models/muse_data.dart';

void main() {
  group('HsiPrecision', () {
    test('should have correct enum values', () {
      expect(HsiPrecision.values.length, equals(4));
      expect(HsiPrecision.good.name, equals('good'));
      expect(HsiPrecision.mediocre.name, equals('mediocre'));
      expect(HsiPrecision.poor.name, equals('poor'));
      expect(HsiPrecision.unknown.name, equals('unknown'));
    });

    test('should have correct integer values', () {
      expect(HsiPrecision.good.value, equals(1));
      expect(HsiPrecision.mediocre.value, equals(2));
      expect(HsiPrecision.poor.value, equals(4));
      expect(HsiPrecision.unknown.value, equals(-1));
    });

    test('should create from integer values', () {
      expect(HsiPrecision.fromValue(1), equals(HsiPrecision.good));
      expect(HsiPrecision.fromValue(2), equals(HsiPrecision.mediocre));
      expect(HsiPrecision.fromValue(4), equals(HsiPrecision.poor));
      expect(HsiPrecision.fromValue(3), equals(HsiPrecision.unknown));
      expect(HsiPrecision.fromValue(0), equals(HsiPrecision.unknown));
      expect(HsiPrecision.fromValue(-1), equals(HsiPrecision.unknown));
    });
  });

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

    test('should create MuseData with new EEG-derived fields', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
        eegQuality: {'EEG1': true, 'EEG2': false, 'EEG3': true, 'EEG4': false},
        hsiPrecision: {'EEG1': HsiPrecision.good, 'EEG2': HsiPrecision.mediocre, 'EEG3': HsiPrecision.poor, 'EEG4': HsiPrecision.unknown},
        derivedEegData: {
          'ALPHA_ABSOLUTE': {'EEG1': 0.5, 'EEG2': 0.6, 'EEG3': 0.4, 'EEG4': 0.7},
          'BETA_RELATIVE': {'EEG1': 0.3, 'EEG2': 0.4, 'EEG3': 0.2, 'EEG4': 0.5},
        },
      );
      
      expect(data.eegQuality, equals({'EEG1': true, 'EEG2': false, 'EEG3': true, 'EEG4': false}));
      expect(data.hsiPrecision, equals({'EEG1': HsiPrecision.good, 'EEG2': HsiPrecision.mediocre, 'EEG3': HsiPrecision.poor, 'EEG4': HsiPrecision.unknown}));
      expect(data.derivedEegData, equals({
        'ALPHA_ABSOLUTE': {'EEG1': 0.5, 'EEG2': 0.6, 'EEG3': 0.4, 'EEG4': 0.7},
        'BETA_RELATIVE': {'EEG1': 0.3, 'EEG2': 0.4, 'EEG3': 0.2, 'EEG4': 0.5},
      }));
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

    test('should serialize and deserialize EEG-derived fields correctly', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
        eegQuality: {'EEG1': true, 'EEG2': false},
        hsiPrecision: {'EEG1': HsiPrecision.good, 'EEG2': HsiPrecision.mediocre},
        derivedEegData: {
          'ALPHA_ABSOLUTE': {'EEG1': 0.5, 'EEG2': 0.6},
        },
      );
      
      final map = data.toMap();
      final deserialized = MuseData.fromMap(map);
      
      expect(deserialized.eegQuality, equals(data.eegQuality));
      expect(deserialized.hsiPrecision, equals(data.hsiPrecision));
      expect(deserialized.derivedEegData, equals(data.derivedEegData));
    });

    test('should parse HSI precision from integer values', () {
      final map = {
        'timestamp': DateTime(2024, 1, 1, 12, 0, 0).millisecondsSinceEpoch,
        'eegData': [1.0, 2.0, 3.0, 4.0],
        'hsiPrecision': {
          'EEG1': 1,  // Should become HsiPrecision.good
          'EEG2': 2,  // Should become HsiPrecision.mediocre
          'EEG3': 4,  // Should become HsiPrecision.poor
          'EEG4': 3,  // Should become HsiPrecision.unknown
        },
      };
      
      final data = MuseData.fromMap(map);
      
      expect(data.hsiPrecision?['EEG1'], equals(HsiPrecision.good));
      expect(data.hsiPrecision?['EEG2'], equals(HsiPrecision.mediocre));
      expect(data.hsiPrecision?['EEG3'], equals(HsiPrecision.poor));
      expect(data.hsiPrecision?['EEG4'], equals(HsiPrecision.unknown));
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
      expect(data.eegQuality, isNull);
      expect(data.hsiPrecision, isNull);
      expect(data.derivedEegData, isNull);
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

    test('should get band powers for specific frequency band and type', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
        derivedEegData: {
          'ALPHA_ABSOLUTE': {'EEG1': 0.5, 'EEG2': 0.6, 'EEG3': 0.4, 'EEG4': 0.7},
          'BETA_RELATIVE': {'EEG1': 0.3, 'EEG2': 0.4, 'EEG3': 0.2, 'EEG4': 0.5},
        },
      );
      
      final alphaAbsolute = data.getBandPowers('alpha', 'absolute');
      expect(alphaAbsolute, equals({'EEG1': 0.5, 'EEG2': 0.6, 'EEG3': 0.4, 'EEG4': 0.7}));
      
      final betaRelative = data.getBandPowers('beta', 'relative');
      expect(betaRelative, equals({'EEG1': 0.3, 'EEG2': 0.4, 'EEG3': 0.2, 'EEG4': 0.5}));
    });

    test('should get alpha band powers', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
        derivedEegData: {
          'ALPHA_ABSOLUTE': {'EEG1': 0.5, 'EEG2': 0.6},
          'ALPHA_RELATIVE': {'EEG1': 0.3, 'EEG2': 0.4},
          'BETA_ABSOLUTE': {'EEG1': 0.1, 'EEG2': 0.2},
        },
      );
      
      final alphaPowers = data.alphaBandPowers;
      expect(alphaPowers, equals({
        'ALPHA_ABSOLUTE': {'EEG1': 0.5, 'EEG2': 0.6},
        'ALPHA_RELATIVE': {'EEG1': 0.3, 'EEG2': 0.4},
      }));
    });

    test('should get other EEG-derived data', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
        derivedEegData: {
          'NOTCH_FILTERED_EEG': {'EEG1': 0.5, 'EEG2': 0.6},
          'VARIANCE_EEG': {'EEG1': 0.1, 'EEG2': 0.2},
          'ALPHA_ABSOLUTE': {'EEG1': 0.3, 'EEG2': 0.4},
        },
      );
      
      final otherDerived = data.otherEegDerived;
      expect(otherDerived, equals({
        'NOTCH_FILTERED_EEG': {'EEG1': 0.5, 'EEG2': 0.6},
        'VARIANCE_EEG': {'EEG1': 0.1, 'EEG2': 0.2},
      }));
    });

    test('should return null for band powers when no derived data', () {
      final data = MuseData(
        timestamp: DateTime(2024, 1, 1, 12, 0, 0),
        eegData: [1.0, 2.0, 3.0, 4.0],
      );
      
      expect(data.alphaBandPowers, isNull);
      expect(data.betaBandPowers, isNull);
      expect(data.derivedEegData, isNull);
    });
  });
}
