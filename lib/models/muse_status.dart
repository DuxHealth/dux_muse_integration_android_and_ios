/// This module defines the [MuseConnectionState] enum, which represents the connection state of a Muse EEG device.
/// It provides properties for connection state, device id, device name, error message, and timestamp.
/// The class includes serialization methods for mapping to and from JSON-like structures.
/// ### MuseStatus Subcomponents
///
/// - **Factory Constructor [`fromMap`]**
///   - Creates a [MuseStatus] instance from a `Map<String, dynamic>`, typically used for deserializing device data received from platform channels or storage.
///   - Handles missing or null fields by providing sensible defaults (e.g., `disconnected` for `connectionState`; `null` for `deviceId`, `deviceName`, `errorMessage`; `DateTime.now()` for `timestamp`).
///
/// - **Serialization Method [`toMap`]**
///   - Converts a [MuseStatus] instance into a `Map<String, dynamic>`, suitable for encoding as JSON or sending over platform channels.
///   - Includes all properties, with optional fields (`deviceId`, `deviceName`, `errorMessage`) included as `null` if unset.

enum MuseConnectionState {
  disconnected,
  connecting,
  connected,
  streaming,
  error,
}

class MuseStatus {
  final MuseConnectionState connectionState;
  final String? deviceId;
  final String? deviceName;
  final String? errorMessage;
  final DateTime timestamp;

  MuseStatus({
    required this.connectionState,
    this.deviceId,
    this.deviceName,
    this.errorMessage,
    required this.timestamp,
  });

  factory MuseStatus.fromMap(Map<String, dynamic> map) {
    return MuseStatus(
      connectionState: MuseConnectionState.values.firstWhere(
        (e) => e.toString() == 'MuseConnectionState.${map['connectionState']}',
        orElse: () => MuseConnectionState.disconnected,
      ),
      deviceId: map['deviceId'],
      deviceName: map['deviceName'],
      errorMessage: map['errorMessage'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'connectionState': connectionState.toString().split('.').last,
      'deviceId': deviceId,
      'deviceName': deviceName,
      'errorMessage': errorMessage,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }
}