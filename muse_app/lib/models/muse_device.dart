/// Represents a Muse EEG device discovered or connected via Bluetooth.
/// 
/// This model encapsulates all information about a Muse device including its
/// identity, connection state, signal strength, and optional metadata like firmware
/// version and battery level. It provides serialization methods for platform channel
/// communication and includes connection timestamps for session tracking.
/// 
/// The device model supports both string-based connection states (for compatibility)
/// and enum-based states (for type safety) and includes comprehensive metadata
/// for device management and debugging.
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

  /// Creates a MuseDevice instance from a map representation.
  /// 
  /// Parses device information from a map (typically received from platform channels)
  /// and creates a MuseDevice instance. Handles type conversion and provides default
  /// values for missing or invalid data.
  /// 
  /// [map] Map containing device information with string keys.
  /// 
  /// Returns a MuseDevice instance with parsed data.
  factory MuseDevice.fromMap(Map<String, dynamic> map) {
    return MuseDevice(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      isConnected: map['isConnected'] ?? false,
      connectionState: map['connectionState']?.toString() ?? '',
      rssi: _parseIntOrNull(map['rssi']) ?? 0,
      model: map['model']?.toString() ?? '',
      firmwareVersion: map['firmwareVersion']?.toString() ?? '',
      batteryLevel: _parseIntOrNull(map['batteryLevel']) ?? 0,
      lastSeen: _parseIntOrNull(map['lastSeen']) ?? 0,
      isPaired: map['isPaired'] ?? false,
      connectionStateEnum: map['connectionStateEnum'] != null 
          ? ConnectionState.values.firstWhere(
              (e) => e.name == map['connectionStateEnum'],
              orElse: () => ConnectionState.disconnected,
            )
          : null,
      connectionStartTime: map['connectionStartTime'] != null 
          ? DateTime.tryParse(map['connectionStartTime'].toString()) ?? null
          : null,
      lastConnectionTime: map['lastConnectionTime'] != null 
          ? DateTime.tryParse(map['lastConnectionTime'].toString()) ?? null
          : null,
      lastConnectionDuration: map['lastConnectionDuration'] != null 
          ? Duration(seconds: _parseIntOrNull(map['lastConnectionDuration']) ?? 0)
          : null,
    );
  }

  /// Helper method to safely parse integer values from dynamic data.
  /// 
  /// Handles various input types (int, String, double) and safely converts them
  /// to integers, returning null for invalid or unparseable values.
  /// 
  /// [value] The dynamic value to parse as an integer.
  /// 
  /// Returns the parsed integer value or null if parsing fails.
  static int? _parseIntOrNull(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) {
      return int.tryParse(value);
    }
    if (value is double) {
      return value.toInt();
    }
    // Try to convert to string first, then parse
    try {
      return int.tryParse(value.toString());
    } catch (e) {
      return null;
    }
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
