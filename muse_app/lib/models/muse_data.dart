/// Represents data received from a Muse EEG device.
/// Provides properties for timestamp, EEG data, accelerometer data, battery level, and data quality indicator.
/// Includes serialization methods for mapping to and from JSON-like structures.
class MuseData {
  final DateTime timestamp;
  final List<double>? eegData; 
  final Map<String, double>? channels; 
  final List<double>? accelerometerData; // X, Y, Z
  final double? batteryLevel;
  final bool isArtifact; // Data quality indicator

  MuseData({
    required this.timestamp,
    this.eegData,
    this.channels,
    this.accelerometerData,
    this.batteryLevel,
    this.isArtifact = false,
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
    };
  }

  /// Get EEG data as a list, optionally including AUX channels
  List<double> get eegDataList => getChannelList(includeAux: false);
  
  /// Get all channels (EEG + AUX) as a list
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
}
