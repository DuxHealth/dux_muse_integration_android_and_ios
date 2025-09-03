/// Represents the precision level of headband fit quality (HSI_PRECISION).
/// 
/// This enum maps the integer values returned by the Muse SDK for headband fit quality
/// to meaningful enum values. The values are based on libmuse SDK documentation where
/// 1 indicates good fit, 2 indicates mediocre fit, and 4 indicates poor fit.
enum HsiPrecision {
  good(1),       // Value 1: Good headband fit
  mediocre(2),   // Value 2: Mediocre headband fit  
  poor(4),       // Value 4: Poor headband fit
  unknown(-1);   // Any other value: Unknown/unrecognized fit quality

  const HsiPrecision(this.value);
  final int value;

  /// Get enum from integer value.
  /// 
  /// Converts an integer value from the Muse SDK to the corresponding HsiPrecision enum.
  /// Returns HsiPrecision.unknown for unrecognized values.
  /// 
  /// [value] The integer value from the SDK.
  /// 
  /// Returns the corresponding HsiPrecision enum value.
  static HsiPrecision fromValue(int value) {
    return HsiPrecision.values.firstWhere(
      (e) => e.value == value,
      orElse: () => HsiPrecision.unknown,
    );
  }
}

/// Represents data received from a Muse EEG device.
/// 
/// This model encapsulates all types of data that can be received from a Muse EEG device,
/// including raw EEG signals, accelerometer data, quality measurements, and derived data
/// like band powers and HSI precision. It provides comprehensive data access methods
/// and serialization support for platform channel communication.
/// 
/// The model supports both legacy EEG data format and the newer channel-based format,
/// with automatic conversion between formats and convenient accessor methods for
/// different data types and frequency bands.
class MuseData {
  final DateTime timestamp;
  final List<double>? eegData; 
  final Map<String, double>? channels; 
  final List<double>? accelerometerData; // X, Y, Z
  final double? batteryLevel;
  final bool isArtifact; // Data quality indicator
  
  // New EEG-derived data fields
  final Map<String, bool>? eegQuality; // IS_GOOD: per-channel electrode contact quality
  final Map<String, HsiPrecision>? hsiPrecision; // HSI_PRECISION: per-channel headband fit quality
  final Map<String, Map<String, double>>? derivedEegData; // Container for EEG-derived data types (band powers, variances, etc.)

  MuseData({
    required this.timestamp,
    this.eegData,
    this.channels,
    this.accelerometerData,
    this.batteryLevel,
    this.isArtifact = false,
    this.eegQuality,
    this.hsiPrecision,
    this.derivedEegData,
  }) : assert(eegData != null || channels != null, 'Either eegData or channels must be provided');

  factory MuseData.fromMap(Map<String, dynamic> map) {
    return MuseData(
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
      eegData: map['eegData'] != null ? List<double>.from(map['eegData']) : null,
      channels: map['channels'] != null ? Map<String, double>.from(map['channels']) : null,
      accelerometerData: map['accelerometerData'] != null 
          ? List<double>.from(map['accelerometerData']) 
          : null,
      batteryLevel: map['batteryLevel']?.toDouble(),
      isArtifact: map['isArtifact'] ?? false,
      eegQuality: map['eegQuality'] != null ? Map<String, bool>.from(map['eegQuality']) : null,
      hsiPrecision: map['hsiPrecision'] != null ? _parseHsiPrecisionMap(map['hsiPrecision']) : null,
      derivedEegData: map['derivedEegData'] != null ? _parseDerivedEegDataMap(map['derivedEegData']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp.millisecondsSinceEpoch,
      if (eegData != null) 'eegData': eegData,
      if (channels != null) 'channels': channels,
      if (accelerometerData != null) 'accelerometerData': accelerometerData,
      if (batteryLevel != null) 'batteryLevel': batteryLevel,
      'isArtifact': isArtifact,
      if (eegQuality != null) 'eegQuality': eegQuality,
      if (hsiPrecision != null) 'hsiPrecision': _serializeHsiPrecisionMap(hsiPrecision!),
      if (derivedEegData != null) 'derivedEegData': derivedEegData,
    };
  }

  /// Get EEG data as a list, excluding AUX channels.
  /// 
  /// Returns only the primary EEG channels (EEG1-EEG4) as a list of double values.
  /// This is the most commonly used format for EEG data processing.
  List<double> get eegDataList => getChannelList(includeAux: false);
  
  /// Get all channels (EEG + AUX) as a list.
  /// 
  /// Returns all available channels including both primary EEG channels and any
  /// auxiliary channels that are present in the data.
  List<double> get allChannelsList => getChannelList(includeAux: true);

  List<double> getChannelList({bool includeAux = false}) {
    if (channels != null) {
      final result = [
        channels!['EEG1'] ?? 0.0,
        channels!['EEG2'] ?? 0.0,
        channels!['EEG3'] ?? 0.0,
        channels!['EEG4'] ?? 0.0,
      ];
      
      if (includeAux) {
        // Only add AUX channels that are actually present in the data
        if (channels!.containsKey('AUX_LEFT')) {
          result.add(channels!['AUX_LEFT']!);
        }
        if (channels!.containsKey('AUX_RIGHT')) {
          result.add(channels!['AUX_RIGHT']!);
        }
        if (channels!.containsKey('AUX1')) {
          result.add(channels!['AUX1']!);
        }
        if (channels!.containsKey('AUX2')) {
          result.add(channels!['AUX2']!);
        }
        if (channels!.containsKey('AUX3')) {
          result.add(channels!['AUX3']!);
        }
        if (channels!.containsKey('AUX4')) {
          result.add(channels!['AUX4']!);
        }
      }
      
      return result;
    }
    return eegData ?? [];
  }

  /// Get all available channel names
  List<String> get channelNames {
    if (channels != null) {
      return channels!.keys.toList();
    }
    return ['EEG1', 'EEG2', 'EEG3', 'EEG4'];
  }

  /// Check if AUX channels are available
  bool get hasAuxChannels {
    if (channels != null) {
      return channels!.keys.any((key) => key.startsWith('AUX'));
    }
    return false;
  }

  /// Get AUX channel data as a map
  Map<String, double> get auxChannels {
    if (channels != null) {
      return Map.fromEntries(
        channels!.entries.where((entry) => entry.key.startsWith('AUX'))
      );
    }
    return {};
  }

  /// Get band power data for a specific frequency band and type
  Map<String, double>? getBandPowers(String band, String type) {
    final key = '${band.toUpperCase()}_${type.toUpperCase()}';
    return derivedEegData?[key];
  }

  /// Get alpha band powers (absolute, relative, score)
  Map<String, Map<String, double>>? get alphaBandPowers {
    final result = <String, Map<String, double>>{};
    if (derivedEegData != null) {
      for (final entry in derivedEegData!.entries) {
        if (entry.key.startsWith('ALPHA_')) {
          result[entry.key] = entry.value;
        }
      }
    }
    return result.isNotEmpty ? result : null;
  }

  /// Get beta band powers (absolute, relative, score)
  Map<String, Map<String, double>>? get betaBandPowers {
    final result = <String, Map<String, double>>{};
    if (derivedEegData != null) {
      for (final entry in derivedEegData!.entries) {
        if (entry.key.startsWith('BETA_')) {
          result[entry.key] = entry.value;
        }
      }
    }
    return result.isNotEmpty ? result : null;
  }

  /// Get delta band powers (absolute, relative, score)
  Map<String, Map<String, double>>? get deltaBandPowers {
    final result = <String, Map<String, double>>{};
    if (derivedEegData != null) {
      for (final entry in derivedEegData!.entries) {
        if (entry.key.startsWith('DELTA_')) {
          result[entry.key] = entry.value;
        }
      }
    }
    return result.isNotEmpty ? result : null;
  }

  /// Get gamma band powers (absolute, relative, score)
  Map<String, Map<String, double>>? get gammaBandPowers {
    final result = <String, Map<String, double>>{};
    if (derivedEegData != null) {
      for (final entry in derivedEegData!.entries) {
        if (entry.key.startsWith('GAMMA_')) {
          result[entry.key] = entry.value;
        }
      }
    }
    return result.isNotEmpty ? result : null;
  }

  /// Get theta band powers (absolute, relative, score)
  Map<String, Map<String, double>>? get thetaBandPowers {
    final result = <String, Map<String, double>>{};
    if (derivedEegData != null) {
      for (final entry in derivedEegData!.entries) {
        if (entry.key.startsWith('THETA_')) {
          result[entry.key] = entry.value;
        }
      }
    }
    return result.isNotEmpty ? result : null;
  }

  /// Get other EEG-derived data (notch filtered, variance)
  Map<String, Map<String, double>>? get otherEegDerived {
    final result = <String, Map<String, double>>{};
    if (derivedEegData != null) {
      for (final entry in derivedEegData!.entries) {
        if (entry.key.startsWith('NOTCH_') || entry.key.startsWith('VARIANCE_')) {
          result[entry.key] = entry.value;
        }
      }
    }
    return result.isNotEmpty ? result : null;
  }

  /// Helper method to parse HSI precision map from JSON
  static Map<String, HsiPrecision>? _parseHsiPrecisionMap(dynamic map) {
    if (map is! Map<String, dynamic>) return null;
    
    return Map.fromEntries(
      map.entries.map((entry) => MapEntry(
        entry.key,
        _parseHsiPrecision(entry.value),
      ))
    );
  }

  /// Helper method to parse HSI precision value from JSON
  static HsiPrecision _parseHsiPrecision(dynamic value) {
    if (value is String) {
      return HsiPrecision.values.firstWhere(
        (e) => e.name == value,
        orElse: () => HsiPrecision.unknown,
      );
    } else if (value is int) {
      return HsiPrecision.fromValue(value);
    } else if (value is double) {
      return HsiPrecision.fromValue(value.toInt());
    }
    return HsiPrecision.unknown;
  }

  /// Helper method to parse derived EEG data map from JSON
  static Map<String, Map<String, double>>? _parseDerivedEegDataMap(dynamic map) {
    if (map is! Map<String, dynamic>) return null;
    
    return Map.fromEntries(
      map.entries.map((entry) => MapEntry(
        entry.key,
        entry.value is Map<String, dynamic> 
            ? Map<String, double>.from(entry.value)
            : <String, double>{},
      ))
    );
  }

  /// Helper method to serialize HSI precision map to JSON
  static Map<String, String> _serializeHsiPrecisionMap(Map<String, HsiPrecision> map) {
    return Map.fromEntries(
      map.entries.map((entry) => MapEntry(entry.key, entry.value.name))
    );
  }
}
