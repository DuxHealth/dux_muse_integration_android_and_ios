/// Represents the connection state of a Muse EEG device.
/// Provides properties for connection state, device id, device name, error message, and timestamp.
/// Includes serialization methods for platform channel communication.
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
