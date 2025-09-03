/// Information about a Muse preset including its signal capabilities.
/// 
/// This class represents a preset configuration for a Muse device, which determines
/// which signals are available for acquisition. Different presets support different
/// combinations of EEG, PPG, optics, and thermistor signals based on the device
/// model and firmware capabilities.
library;

class PresetOption {
  final String name;
  final String description;
  final bool supportsEeg;
  final bool supportsPpg;
  final bool supportsOptics;
  final bool supportsThermistor;

  const PresetOption({
    required this.name,
    required this.description,
    required this.supportsEeg,
    required this.supportsPpg,
    required this.supportsOptics,
    required this.supportsThermistor,
  });

  /// Create PresetOption from a map returned by the native side.
  factory PresetOption.fromMap(Map<String, dynamic> map) {
    return PresetOption(
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      supportsEeg: map['supportsEeg'] as bool? ?? false,
      supportsPpg: map['supportsPpg'] as bool? ?? false,
      supportsOptics: map['supportsOptics'] as bool? ?? false,
      supportsThermistor: map['supportsThermistor'] as bool? ?? false,
    );
  }

  @override
  String toString() {
    return 'PresetOption(name: $name, description: $description, supportsEeg: $supportsEeg, supportsPpg: $supportsPpg, supportsOptics: $supportsOptics, supportsThermistor: $supportsThermistor)';
  }
}
