/// Represents data received from a Muse EEG device.
/// Provides properties for timestamp, EEG data, accelerometer data, battery level, and data quality indicator.
/// Includes serialization methods for mapping to and from JSON-like structures.
class MuseData {
  final DateTime timestamp;
  final List<double> eegData; // 4 channels: TP9, AF7, AF8, TP10
  final List<double>? accelerometerData; // X, Y, Z
  final double? batteryLevel;
  final bool isArtifact; // Data quality indicator

  MuseData({
    required this.timestamp,
    required this.eegData,
    this.accelerometerData,
    this.batteryLevel,
    this.isArtifact = false,
  });

  factory MuseData.fromMap(Map<String, dynamic> map) {
    return MuseData(
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
      eegData: List<double>.from(map['eegData'] ?? []),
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
      'eegData': eegData,
      'accelerometerData': accelerometerData,
      'batteryLevel': batteryLevel,
      'isArtifact': isArtifact,
    };
  }
}
