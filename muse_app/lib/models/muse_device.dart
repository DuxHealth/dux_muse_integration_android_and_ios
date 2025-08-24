/// Represents a Muse EEG device discovered or connected via Bluetooth.
/// Provides properties for device identification, connection status, signal strength, and optional metadata.
/// Includes serialization methods and string representation for debugging.
class MuseDevice {
  final String id;
  final String name;
  final String address;
  final bool isConnected;
  final int rssi; // Signal strength
  final String? model;
  final String? firmwareVersion;

  MuseDevice({
    required this.id,
    required this.name,
    required this.address,
    this.isConnected = false,
    this.rssi = 0,
    this.model,
    this.firmwareVersion,
  });

  factory MuseDevice.fromMap(Map<String, dynamic> map) {
    return MuseDevice(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      isConnected: map['isConnected'] ?? false,
      rssi: map['rssi'] ?? 0,
      model: map['model'],
      firmwareVersion: map['firmwareVersion'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'isConnected': isConnected,
      'rssi': rssi,
      'model': model,
      'firmwareVersion': firmwareVersion,
    };
  }

  @override
  String toString() {
    return 'MuseDevice(id: $id, name: $name, address: $address, isConnected: $isConnected)';
  }
}
