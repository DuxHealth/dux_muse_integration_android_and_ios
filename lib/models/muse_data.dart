/// This module defines the [MuseData] class, which represents the data received from a Muse EEG device.
/// It provides properties for timestamp, EEG data, accelerometer data, battery level, and data quality indicator.
/// The class includes serialization methods for mapping to and from JSON-like structures.
/// ### MuseData Subcomponents
///
/// - **Factory Constructor [`fromMap`]**
///   - Creates a [MuseData] instance from a `Map<String, dynamic>`, typically used for deserializing device data received from platform channels or storage.
///   - Handles missing or null fields by providing sensible defaults (e.g., empty list for `eegData`; `null` for `accelerometerData`; `0` for `batteryLevel`; `false` for `isArtifact`).
///
/// - **Serialization Method [`toMap`]**
///   - Converts a [MuseData] instance into a `Map<String, dynamic>`, suitable for encoding as JSON or sending over platform channels.
///   - Includes all properties, with optional fields (`accelerometerData`, `batteryLevel`, `isArtifact`) included as `null` if unset.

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