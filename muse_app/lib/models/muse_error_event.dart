/// Represents a standardized error event from the native platform
class MuseErrorEvent {
  final String code;
  final String message;
  final String operation;
  final String? deviceId;
  final String? details;
  final int timestamp;

  const MuseErrorEvent({
    required this.code,
    required this.message,
    required this.operation,
    this.deviceId,
    this.details,
    required this.timestamp,
  });

  /// Creates a MuseErrorEvent from a map representation
  static MuseErrorEvent? fromMap(Map<String, dynamic> map) {
    try {
      final code = map['code'] as String?;
      final message = map['message'] as String?;
      final operation = map['operation'] as String?;
      final timestamp = map['timestamp'] as int?;

      if (code == null || message == null || operation == null || timestamp == null) {
        return null;
      }

      return MuseErrorEvent(
        code: code,
        message: message,
        operation: operation,
        deviceId: map['deviceId'] as String?,
        details: map['details'] as String?,
        timestamp: timestamp,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  String toString() {
    return 'MuseErrorEvent(code: $code, message: $message, operation: $operation, deviceId: $deviceId, details: $details, timestamp: $timestamp)';
  }
}
