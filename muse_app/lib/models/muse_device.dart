/// Represents a Muse EEG device discovered or connected via Bluetooth.
/// Provides properties for device identification, connection status, signal strength, and optional metadata.
/// Includes serialization methods and string representation for debugging.
import 'connection_state.dart';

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
  
  // Add new connection state field
  final ConnectionState? connectionStateEnum;
  
  // Add connection timestamps
  final DateTime? connectionStartTime;
  final DateTime? lastConnectionTime;
  final Duration? lastConnectionDuration;

  const MuseDevice({
    required this.id,
    required this.name,
    required this.address,
    required this.isConnected,
    required this.connectionState,
    required this.rssi,
    required this.model,
    required this.firmwareVersion,
    required this.batteryLevel,
    required this.lastSeen,
    required this.isPaired,
    this.connectionStateEnum,
    this.connectionStartTime,
    this.lastConnectionTime,
    this.lastConnectionDuration,
  });

  factory MuseDevice.fromMap(Map<String, dynamic> map) {
    return MuseDevice(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      isConnected: map['isConnected'] ?? false,
      connectionState: map['connectionState'] ?? '',
      rssi: map['rssi'] ?? 0,
      model: map['model'] ?? '',
      firmwareVersion: map['firmwareVersion'] ?? '',
      batteryLevel: map['batteryLevel'] ?? 0,
      lastSeen: map['lastSeen'] ?? 0,
      isPaired: map['isPaired'] ?? false,
      connectionStateEnum: map['connectionStateEnum'] != null 
          ? ConnectionState.values.firstWhere(
              (e) => e.name == map['connectionStateEnum'],
              orElse: () => ConnectionState.disconnected,
            )
          : null,
      connectionStartTime: map['connectionStartTime'] != null 
          ? DateTime.parse(map['connectionStartTime'])
          : null,
      lastConnectionTime: map['lastConnectionTime'] != null 
          ? DateTime.parse(map['lastConnectionTime'])
          : null,
      lastConnectionDuration: map['lastConnectionDuration'] != null 
          ? Duration(seconds: map['lastConnectionDuration'])
          : null,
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
      'connectionStateEnum': connectionStateEnum?.name,
      'connectionStartTime': connectionStartTime?.toIso8601String(),
      'lastConnectionTime': lastConnectionTime?.toIso8601String(),
      'lastConnectionDuration': lastConnectionDuration?.inSeconds,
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
    ConnectionState? connectionStateEnum,
    DateTime? connectionStartTime,
    DateTime? lastConnectionTime,
    Duration? lastConnectionDuration,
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
      connectionStateEnum: connectionStateEnum ?? this.connectionStateEnum,
      connectionStartTime: connectionStartTime ?? this.connectionStartTime,
      lastConnectionTime: lastConnectionTime ?? this.lastConnectionTime,
      lastConnectionDuration: lastConnectionDuration ?? this.lastConnectionDuration,
    );
  }

  @override
  String toString() {
    return 'MuseDevice(id: $id, name: $name, address: $address, isConnected: $isConnected, connectionState: $connectionState, connectionStateEnum: $connectionStateEnum)';
  }
}
