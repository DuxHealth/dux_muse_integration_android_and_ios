/// This module defines the [MuseDevice] class, which represents a Muse EEG device discovered or connected via Bluetooth.
/// It provides properties for device identification, connection status, signal strength, and optional metadata such as model and firmware version.
/// The class includes serialization methods for mapping to and from JSON-like structures.
/// ### MuseDevice Subcomponents
///
/// - **Factory Constructor [`fromMap`]**
///   - Creates a [MuseDevice] instance from a `Map<String, dynamic>`, typically used for deserializing device data received from platform channels or storage.
///   - Handles missing or null fields by providing sensible defaults (e.g., empty string for `id`, `name`, `address`; `false` for `isConnected`; `0` for `rssi`).
///
/// - **Serialization Method [`toMap`]**
///   - Converts a [MuseDevice] instance into a `Map<String, dynamic>`, suitable for encoding as JSON or sending over platform channels.
///   - Includes all properties, with optional fields (`model`, `firmwareVersion`) included as `null` if unset.
///
/// - **String Representation [`toString`]**
///   - Provides a concise string summary of the device, useful for debugging and logging.
///   - Displays key identifying fields: `id`, `name`, `address`, and `isConnected` status.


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