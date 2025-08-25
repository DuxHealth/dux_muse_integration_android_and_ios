/// Represents a Muse EEG device discovered or connected via Bluetooth.
/// Provides properties for device identification, connection status, signal strength, and optional metadata.
/// Includes serialization methods and string representation for debugging.
class MuseDevice {
  final String id;
  final String name;
  final String address;
  final bool isConnected;
  final String connectionState;
  final int rssi; // Signal strength
  final String? model;
  final String? firmwareVersion;
  final int? batteryLevel;
  final int? lastSeen;
  final bool? isPaired;

  MuseDevice({
    required this.id,
    required this.name,
    required this.address,
    this.isConnected = false,
    this.connectionState = 'DISCONNECTED',
    this.rssi = 0,
    this.model,
    this.firmwareVersion,
    this.batteryLevel,
    this.lastSeen,
    this.isPaired,
  });

  factory MuseDevice.fromMap(Map<String, dynamic> map) {
    return MuseDevice(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      isConnected: map['isConnected'] ?? false,
      connectionState: map['connectionState'] ?? 'DISCONNECTED',
      rssi: map['rssi'] ?? 0,
      model: map['model'],
      firmwareVersion: map['firmwareVersion'],
      batteryLevel: _parseIntOrNull(map['batteryLevel']),
      lastSeen: _parseIntOrNull(map['lastSeen']),
      isPaired: map['isPaired'],
    );
  }

  // Add this helper method after the fromMap method
  static int? _parseIntOrNull(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'isConnected': isConnected,
      'connectionState': connectionState,
      'rssi': rssi,
      'model': model,
      'firmwareVersion': firmwareVersion,
      'batteryLevel': batteryLevel,
      'lastSeen': lastSeen,
      'isPaired': isPaired,
    };
  }

  MuseDevice copyWith({
    String? id,
    String? name,
    String? address,
    bool? isConnected,
    String? connectionState,
    int? rssi,
    String? model,
    String? firmwareVersion,
    int? batteryLevel,
    int? lastSeen,
    bool? isPaired,
  }) {
    return MuseDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      isConnected: isConnected ?? this.isConnected,
      connectionState: connectionState ?? this.connectionState,
      rssi: rssi ?? this.rssi,
      model: model ?? this.model,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      lastSeen: lastSeen ?? this.lastSeen,
      isPaired: isPaired ?? this.isPaired,
    );
  }

  @override
  String toString() {
    return 'MuseDevice(id: $id, name: $name, address: $address, isConnected: $isConnected, connectionState: $connectionState)';
  }
}
