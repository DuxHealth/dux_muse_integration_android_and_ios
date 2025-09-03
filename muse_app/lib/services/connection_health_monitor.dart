/// Connection health monitor for Muse EEG devices.
/// 
/// This service monitors and tracks the health and quality of connections to Muse EEG
/// devices, providing comprehensive metrics, trend analysis, and health alerts.
/// It calculates quality scores based on signal strength, latency, packet loss,
/// and data transfer rates.
/// 
/// Features:
/// - Real-time connection quality monitoring
/// - Health status classification (excellent, good, fair, poor, critical)
/// - Trend analysis and performance tracking
/// - Health alerts for status changes
/// - Configurable health thresholds
/// - Comprehensive health reporting
import 'dart:async';
import 'dart:math' as math;
import '../models/connection_state.dart';
import 'logging_service.dart';

/// Connection quality metrics.
/// 
/// This class encapsulates various metrics that contribute to connection quality
/// assessment, including signal strength, latency, packet loss, and data transfer
/// rates. It provides a calculated quality score based on these metrics.
class ConnectionMetrics {
  final double signalStrength;      // RSSI value (-100 to 0, higher is better)
  final int latency;                // Connection latency in milliseconds
  final double packetLoss;          // Packet loss percentage (0-100)
  final int dataRate;               // Data transfer rate in bytes/second
  final DateTime timestamp;

  const ConnectionMetrics({
    required this.signalStrength,
    required this.latency,
    required this.packetLoss,
    required this.dataRate,
    required this.timestamp,
  });

  /// Calculate overall quality score (0-100)
  double get qualityScore {
    // Normalize signal strength (-100 to 0 -> 0 to 100)
    final signalScore = ((signalStrength + 100) / 100) * 100;
    
    // Normalize latency (0 to 1000ms -> 100 to 0)
    final latencyScore = math.max(0, 100 - (latency / 10));
    
    // Packet loss score (0% to 100% -> 100 to 0)
    final packetScore = 100 - packetLoss;
    
    // Data rate score (0 to 10000 bytes/s -> 0 to 100)
    final dataScore = math.min(100, (dataRate / 100));
    
    // Weighted average
    return (signalScore * 0.3 + latencyScore * 0.3 + packetScore * 0.3 + dataScore * 0.1);
  }

  @override
  String toString() {
    return 'Quality: ${qualityScore.toStringAsFixed(1)}/100 | Signal: ${signalStrength.toStringAsFixed(1)}dBm | Latency: ${latency}ms | Loss: ${packetLoss.toStringAsFixed(1)}% | Rate: ${dataRate}B/s';
  }
}

/// Health status levels
enum HealthStatus {
  excellent,   // 90-100: Optimal performance
  good,        // 70-89:  Good performance
  fair,        // 50-69:  Acceptable performance
  poor,        // 30-49:  Performance issues
  critical,    // 0-29:   Critical issues
}

/// Health threshold configuration
class HealthThresholds {
  final double excellentThreshold;
  final double goodThreshold;
  final double fairThreshold;
  final double poorThreshold;

  const HealthThresholds({
    this.excellentThreshold = 90.0,
    this.goodThreshold = 70.0,
    this.fairThreshold = 50.0,
    this.poorThreshold = 30.0,
  });

  /// Get health status from quality score
  HealthStatus getStatus(double qualityScore) {
    if (qualityScore >= excellentThreshold) return HealthStatus.excellent;
    if (qualityScore >= goodThreshold) return HealthStatus.good;
    if (qualityScore >= fairThreshold) return HealthStatus.fair;
    if (qualityScore >= poorThreshold) return HealthStatus.poor;
    return HealthStatus.critical;
  }
}

/// Health alert information
class HealthAlert {
  final String deviceId;
  final HealthStatus previousStatus;
  final HealthStatus currentStatus;
  final String message;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  const HealthAlert({
    required this.deviceId,
    required this.previousStatus,
    required this.currentStatus,
    required this.message,
    required this.timestamp,
    this.metadata,
  });

  @override
  String toString() {
    return 'Health Alert: $deviceId ${previousStatus.name} → ${currentStatus.name}: $message';
  }
}

/// Manages connection health monitoring and metrics
class ConnectionHealthMonitor {
  static const String _prefsKey = 'connection_health_data';
  
  final LoggingService _log = LoggingService();
  final Map<String, List<ConnectionMetrics>> _metricsHistory = {};
  final Map<String, HealthStatus> _currentHealthStatus = {};
  final List<HealthAlert> _healthAlerts = [];
  final HealthThresholds _thresholds;
  
  /// Default health thresholds
  static const HealthThresholds defaultThresholds = HealthThresholds();

  ConnectionHealthMonitor({HealthThresholds? thresholds})
      : _thresholds = thresholds ?? defaultThresholds;

  /// Record connection metrics for a device
  void recordMetrics(String deviceId, ConnectionMetrics metrics) {
    _metricsHistory.putIfAbsent(deviceId, () => []).add(metrics);
    
    // Keep only last 100 metrics per device
    if (_metricsHistory[deviceId]!.length > 100) {
      _metricsHistory[deviceId]!.removeAt(0);
    }

    // Update health status
    final previousStatus = _currentHealthStatus[deviceId];
    final currentStatus = _thresholds.getStatus(metrics.qualityScore);
    _currentHealthStatus[deviceId] = currentStatus;

    // Check for status changes and generate alerts
    if (previousStatus != null && previousStatus != currentStatus) {
      _generateHealthAlert(deviceId, previousStatus, currentStatus, metrics);
    }

    _log.debug('Recorded metrics for $deviceId: ${metrics.qualityScore.toStringAsFixed(1)}/100');
  }

  /// Generate health alert for status change
  void _generateHealthAlert(
    String deviceId,
    HealthStatus previousStatus,
    HealthStatus currentStatus,
    ConnectionMetrics metrics,
  ) {
    final alert = HealthAlert(
      deviceId: deviceId,
      previousStatus: previousStatus,
      currentStatus: currentStatus,
      message: _generateAlertMessage(previousStatus, currentStatus, metrics),
      timestamp: DateTime.now(),
      metadata: {
        'qualityScore': metrics.qualityScore,
        'signalStrength': metrics.signalStrength,
        'latency': metrics.latency,
        'packetLoss': metrics.packetLoss,
      },
    );

    _healthAlerts.add(alert);
    
    // Keep only last 50 alerts
    if (_healthAlerts.length > 50) {
      _healthAlerts.removeAt(0);
    }

    _log.warn('Health alert generated: $alert');
  }

  /// Generate alert message based on status change
  String _generateAlertMessage(
    HealthStatus previousStatus,
    HealthStatus currentStatus,
    ConnectionMetrics metrics,
  ) {
    if (currentStatus.index < previousStatus.index) {
      // Status improved (lower index is better)
      return 'Connection health improved from ${previousStatus.name} to ${currentStatus.name}';
    } else if (currentStatus.index > previousStatus.index) {
      // Status degraded (higher index is worse)
      return 'Connection health degraded from ${previousStatus.name} to ${currentStatus.name}';
    }
    return 'Connection health status changed';
  }

  /// Get current health status for a device
  HealthStatus? getDeviceHealthStatus(String deviceId) {
    return _currentHealthStatus[deviceId];
  }

  /// Get recent metrics for a device
  List<ConnectionMetrics> getDeviceMetrics(String deviceId, {int count = 10}) {
    final metrics = _metricsHistory[deviceId] ?? [];
    if (metrics.length <= count) return metrics;
    return metrics.sublist(metrics.length - count);
  }

  /// Get average metrics for a device over time period
  ConnectionMetrics? getAverageMetrics(String deviceId, Duration timePeriod) {
    final metrics = getDeviceMetrics(deviceId, count: 100);
    if (metrics.isEmpty) return null;

    final cutoffTime = DateTime.now().subtract(timePeriod);
    final recentMetrics = metrics.where((m) => m.timestamp.isAfter(cutoffTime)).toList();
    
    if (recentMetrics.isEmpty) return null;

    final avgSignal = recentMetrics.map((m) => m.signalStrength).reduce((a, b) => a + b) / recentMetrics.length;
    final avgLatency = recentMetrics.map((m) => m.latency).reduce((a, b) => a + b) / recentMetrics.length;
    final avgPacketLoss = recentMetrics.map((m) => m.packetLoss).reduce((a, b) => a + b) / recentMetrics.length;
    final avgDataRate = recentMetrics.map((m) => m.dataRate).reduce((a, b) => a + b) / recentMetrics.length;

    return ConnectionMetrics(
      signalStrength: avgSignal,
      latency: avgLatency.round(),
      packetLoss: avgPacketLoss,
      dataRate: avgDataRate.round(),
      timestamp: DateTime.now(),
    );
  }

  /// Get health trends for a device
  Map<String, dynamic> getDeviceHealthTrends(String deviceId) {
    final metrics = getDeviceMetrics(deviceId, count: 20);
    if (metrics.length < 2) return {};

    final recentMetrics = metrics.sublist(metrics.length - 10);
    final olderMetrics = metrics.sublist(0, math.min(10, metrics.length - 10));

    if (olderMetrics.isEmpty) return {};

    final recentAvg = recentMetrics.map((m) => m.qualityScore).reduce((a, b) => a + b) / recentMetrics.length;
    final olderAvg = olderMetrics.map((m) => m.qualityScore).reduce((a, b) => a + b) / olderMetrics.length;
    final trend = recentAvg - olderAvg;

    return {
      'trend': trend > 0 ? 'improving' : trend < 0 ? 'degrading' : 'stable',
      'trendValue': trend,
      'recentAverage': recentAvg,
      'previousAverage': olderAvg,
      'changePercentage': (trend / olderAvg) * 100,
    };
  }

  /// Get all health alerts
  List<HealthAlert> getHealthAlerts({int count = 20}) {
    if (_healthAlerts.length <= count) return _healthAlerts;
    return _healthAlerts.sublist(_healthAlerts.length - count);
  }

  /// Get health alerts for a specific device
  List<HealthAlert> getDeviceHealthAlerts(String deviceId, {int count = 10}) {
    final deviceAlerts = _healthAlerts.where((a) => a.deviceId == deviceId).toList();
    if (deviceAlerts.length <= count) return deviceAlerts;
    return deviceAlerts.sublist(deviceAlerts.length - count);
  }

  /// Get comprehensive health summary for a device
  Map<String, dynamic> getDeviceHealthSummary(String deviceId) {
    final currentStatus = getDeviceHealthStatus(deviceId);
    final recentMetrics = getDeviceMetrics(deviceId, count: 5);
    final trends = getDeviceHealthTrends(deviceId);
    final alerts = getDeviceHealthAlerts(deviceId, count: 5);

    return {
      'deviceId': deviceId,
      'currentHealthStatus': currentStatus?.name,
      'currentQualityScore': recentMetrics.isNotEmpty ? recentMetrics.last.qualityScore : null,
      'averageQualityScore': recentMetrics.isNotEmpty 
          ? recentMetrics.map((m) => m.qualityScore).reduce((a, b) => a + b) / recentMetrics.length 
          : null,
      'trends': trends,
      'recentAlerts': alerts.map((a) => a.message).toList(),
      'metricsCount': _metricsHistory[deviceId]?.length ?? 0,
      'lastUpdate': recentMetrics.isNotEmpty ? recentMetrics.last.timestamp.toIso8601String() : null,
    };
  }

  /// Get overall health summary for all devices
  Map<String, dynamic> getAllDevicesHealthSummary() {
    final deviceSummaries = <String, dynamic>{};
    final deviceIds = _metricsHistory.keys.toList();

    for (final deviceId in deviceIds) {
      deviceSummaries[deviceId] = getDeviceHealthSummary(deviceId);
    }

    final totalDevices = deviceIds.length;
    final healthyDevices = _currentHealthStatus.values
        .where((status) => status == HealthStatus.excellent || status == HealthStatus.good)
        .length;
    
    return {
      'totalDevices': totalDevices,
      'healthyDevices': healthyDevices,
      'healthPercentage': totalDevices > 0 ? (healthyDevices / totalDevices) * 100 : 0,
      // List of device IDs for simple membership assertions in tests/consumers
      'devices': deviceIds,
      // Detailed per-device summaries
      'deviceSummaries': deviceSummaries,
      'totalAlerts': _healthAlerts.length,
      'recentAlerts': getHealthAlerts(count: 5).map((a) => a.toString()).toList(),
    };
  }

  /// Clear health data for a device
  void clearDeviceHealthData(String deviceId) {
    _metricsHistory.remove(deviceId);
    _currentHealthStatus.remove(deviceId);
    _healthAlerts.removeWhere((a) => a.deviceId == deviceId);
    _log.info('Cleared health data for device $deviceId');
  }

  /// Clear all health data
  void clearAllHealthData() {
    _metricsHistory.clear();
    _currentHealthStatus.clear();
    _healthAlerts.clear();
    _log.info('Cleared all health data');
  }
}
