/// Represents comprehensive information about a Muse EEG device.
/// Contains device identity, connection state, firmware details, and signal configuration.
class DeviceInfo {
  final String deviceId;
  final String name;
  final String model;
  final String family;
  final String connectionState;
  final String? serialNumber;
  final double? samplingFrequencyHz;
  final double? gain;
  final String? firmwareVersion;
  final String? firmwareBuild;
  final String? firmwareType;
  final double? batteryPercent;
  final List<String> eegChannels;

  const DeviceInfo({
    required this.deviceId,
    required this.name,
    required this.model,
    required this.family,
    required this.connectionState,
    this.serialNumber,
    this.samplingFrequencyHz,
    this.gain,
    this.firmwareVersion,
    this.firmwareBuild,
    this.firmwareType,
    this.batteryPercent,
    required this.eegChannels,
  });

  /// Creates a DeviceInfo instance from a map of device information.
  /// 
  /// Returns a DeviceInfo instance or null if required fields are missing.
  /// 
  /// The [map] parameter contains the device information fields.
  static DeviceInfo? fromMap(Map<String, dynamic> map) {
    try {
      // Required fields
      final deviceId = map['deviceId'] as String?;
      final name = map['name'] as String?;
      final model = map['model'] as String?;
      final family = map['family'] as String?;
      final connectionState = map['connectionState'] as String?;
      final eegChannels = map['eegChannels'] as List<dynamic>?;

      if (deviceId == null || name == null || model == null || 
          family == null || connectionState == null || eegChannels == null) {
        return null;
      }

      return DeviceInfo(
        deviceId: deviceId,
        name: name,
        model: model,
        family: family,
        connectionState: connectionState,
        serialNumber: map['serialNumber'] as String?,
        samplingFrequencyHz: (map['samplingFrequencyHz'] as num?)?.toDouble(),
        gain: (map['gain'] as num?)?.toDouble(),
        firmwareVersion: map['firmwareVersion'] as String?,
        firmwareBuild: map['firmwareBuild'] as String?,
        firmwareType: map['firmwareType'] as String?,
        batteryPercent: (map['batteryPercent'] as num?)?.toDouble(),
        eegChannels: eegChannels.map((e) => e.toString()).toList(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Converts the DeviceInfo instance to a map.
  /// 
  /// Returns a map containing all device information fields.
  Map<String, dynamic> toMap() {
    return {
      'deviceId': deviceId,
      'name': name,
      'model': model,
      'family': family,
      'connectionState': connectionState,
      'serialNumber': serialNumber,
      'samplingFrequencyHz': samplingFrequencyHz,
      'gain': gain,
      'firmwareVersion': firmwareVersion,
      'firmwareBuild': firmwareBuild,
      'firmwareType': firmwareType,
      'batteryPercent': batteryPercent,
      'eegChannels': eegChannels,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeviceInfo &&
        other.deviceId == deviceId &&
        other.name == name &&
        other.model == model &&
        other.family == family &&
        other.connectionState == connectionState &&
        other.serialNumber == serialNumber &&
        other.samplingFrequencyHz == samplingFrequencyHz &&
        other.gain == gain &&
        other.firmwareVersion == firmwareVersion &&
        other.firmwareBuild == firmwareBuild &&
        other.firmwareType == firmwareType &&
        other.batteryPercent == batteryPercent &&
        other.eegChannels.length == eegChannels.length &&
        other.eegChannels.every((e) => eegChannels.contains(e));
  }

  @override
  int get hashCode {
    return Object.hash(
      deviceId,
      name,
      model,
      family,
      connectionState,
      serialNumber,
      samplingFrequencyHz,
      gain,
      firmwareVersion,
      firmwareBuild,
      firmwareType,
      batteryPercent,
      Object.hashAll(eegChannels),
    );
  }

  @override
  String toString() {
    return 'DeviceInfo(deviceId: $deviceId, name: $name, model: $model, family: $family, connectionState: $connectionState, serialNumber: $serialNumber, samplingFrequencyHz: $samplingFrequencyHz, gain: $gain, firmwareVersion: $firmwareVersion, firmwareBuild: $firmwareBuild, firmwareType: $firmwareType, batteryPercent: $batteryPercent, eegChannels: $eegChannels)';
  }
}
