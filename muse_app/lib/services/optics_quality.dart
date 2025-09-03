/// Service for deriving fNIRS (optics) quality metrics from raw OPTICS stream data.
/// 
/// This service provides optional derived quality metrics that go beyond the basic
/// artifacts detection (headbandOn status) by analyzing the actual optics signal
/// characteristics like variance, range, and saturation. It processes raw OPTICS
/// data in real-time to generate quality scores and assessments for each channel.
/// 
/// The service uses statistical analysis of signal characteristics to determine
/// quality levels and can identify issues like signal saturation, noise, and
/// poor contact quality.
/// 
/// Usage:
/// ```dart
/// final opticsQuality = OpticsQualityService();
/// 
/// // Enable derived quality metrics
/// opticsQuality.enableDerivedQuality = true;
/// 
/// // Subscribe to derived quality stream
/// opticsQuality.derivedQualityStream.listen((quality) {
///   print('Channel ${quality.channel}: ${quality.qualityScore} - ${quality.reason}');
/// });
/// 
/// // Feed raw OPTICS data to generate quality metrics
/// opticsQuality.processOpticsData(opticsData);
/// ```

import 'dart:async';
import 'dart:math';

/// Quality assessment for a single optics channel.
/// 
/// This class represents the quality assessment for a single optics channel,
/// including the quality score, reason for the assessment, and optional
/// metadata about the signal characteristics that led to the assessment.
class OpticsChannelQuality {
  /// Channel identifier (e.g., 'OPTICS1', 'OPTICS2')
  final String channel;
  
  /// Quality score from 0.0 (poor) to 1.0 (excellent)
  final double qualityScore;
  
  /// Reason for the quality assessment
  final String reason;
  
  /// Timestamp when this quality assessment was generated
  final DateTime timestamp;
  
  /// Additional metadata about the quality assessment
  final Map<String, dynamic> metadata;

  const OpticsChannelQuality({
    required this.channel,
    required this.qualityScore,
    required this.reason,
    required this.timestamp,
    this.metadata = const {},
  });

  /// Create from a Map representation
  factory OpticsChannelQuality.fromMap(Map<String, dynamic> map) {
    return OpticsChannelQuality(
      channel: map['channel'] as String,
      qualityScore: (map['qualityScore'] as num).toDouble(),
      reason: map['reason'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }

  /// Convert to Map representation
  Map<String, dynamic> toMap() {
    return {
      'channel': channel,
      'qualityScore': qualityScore,
      'reason': reason,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'metadata': metadata,
    };
  }

  @override
  String toString() {
    return 'OpticsChannelQuality(channel: $channel, score: ${qualityScore.toStringAsFixed(2)}, reason: $reason)';
  }
}

/// Complete optics quality assessment for all channels
class OpticsQualityAssessment {
  /// Quality assessment for each channel
  final Map<String, OpticsChannelQuality> channels;
  
  /// Overall quality score (average of all channels)
  final double overallQualityScore;
  
  /// Timestamp when this assessment was generated
  final DateTime timestamp;
  
  /// Device ID this assessment is for
  final String deviceId;

  const OpticsQualityAssessment({
    required this.channels,
    required this.overallQualityScore,
    required this.timestamp,
    required this.deviceId,
  });

  /// Create from a Map representation
  factory OpticsQualityAssessment.fromMap(Map<String, dynamic> map) {
    final channelsData = map['channels'] as Map<dynamic, dynamic>?;
    final channelsMap = channelsData?.map(
      (key, value) => MapEntry(key.toString(), OpticsChannelQuality.fromMap(value as Map<String, dynamic>)),
    ) ?? <String, OpticsChannelQuality>{};
    
    return OpticsQualityAssessment(
      channels: channelsMap,
      overallQualityScore: (map['overallQualityScore'] as num).toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      deviceId: map['deviceId'] as String,
    );
  }

  /// Convert to Map representation
  Map<String, dynamic> toMap() {
    return {
      'channels': channels.map((key, value) => MapEntry(key, value.toMap())),
      'overallQualityScore': overallQualityScore,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'deviceId': deviceId,
    };
  }

  @override
  String toString() {
    return 'OpticsQualityAssessment(device: $deviceId, overall: ${overallQualityScore.toStringAsFixed(2)}, channels: ${channels.length})';
  }
}

/// Service for deriving fNIRS quality metrics from raw OPTICS data
class OpticsQualityService {
  /// Whether derived quality metrics are enabled
  bool _enableDerivedQuality = false;
  
  /// Getter for derived quality flag
  bool get enableDerivedQuality => _enableDerivedQuality;
  
  /// Setter for derived quality flag
  set enableDerivedQuality(bool value) {
    _enableDerivedQuality = value;
    if (!value) {
      // Clear any stored data when disabling
      _clearStoredData();
    }
  }

  /// Buffer size for calculating variance and range metrics
  static const int _bufferSize = 100;
  
  /// Data buffers per device and channel
  final Map<String, Map<String, List<double>>> _dataBuffers = {};
  
  /// Quality thresholds
  static const double _varianceThreshold = 0.1; // Low variance indicates poor signal
  static const double _rangeThreshold = 0.5;    // Low range indicates saturation or poor contact
  static const double _saturationThreshold = 0.95; // High values indicate saturation
  
  /// Stream controller for derived quality assessments
  final StreamController<OpticsQualityAssessment> _qualityController = 
      StreamController<OpticsQualityAssessment>.broadcast();
  
  /// Stream of derived quality assessments
  Stream<OpticsQualityAssessment> get derivedQualityStream => _qualityController.stream;
  
  /// Per-device filtered quality streams
  Stream<OpticsQualityAssessment> derivedQualityStreamFor(String deviceId) {
    return derivedQualityStream.where((assessment) => assessment.deviceId == deviceId);
  }

  /// Process raw OPTICS data to generate quality metrics
  /// 
  /// This method analyzes the optics signal characteristics and generates
  /// quality scores based on variance, range, and saturation checks.
  void processOpticsData(Map<String, dynamic> opticsData) {
    if (!_enableDerivedQuality) return;
    
    try {
      final deviceId = opticsData['deviceId'] as String?;
      final payload = opticsData['payload'] as Map<String, dynamic>?;
      
      if (deviceId == null || payload == null) return;
      
      final channelsData = payload['channels'] as Map<dynamic, dynamic>?;
      if (channelsData == null) return;
      
      // Convert to Map<String, dynamic> safely
      final channels = channelsData.map((key, value) => MapEntry(key.toString(), value));
      
      // Process each channel
      final Map<String, OpticsChannelQuality> channelQualities = {};
      
      channels.forEach((channelName, channelData) {
        if (channelData is num) {
          final quality = _assessChannelQuality(deviceId, channelName, [(channelData as num).toDouble()]);
          if (quality != null) {
            channelQualities[channelName] = quality;
          }
        } else if (channelData is List<dynamic>) {
          final values = channelData.map((v) => (v as num).toDouble()).toList();
          final quality = _assessChannelQuality(deviceId, channelName, values);
          if (quality != null) {
            channelQualities[channelName] = quality;
          }
        }
      });
      
      if (channelQualities.isNotEmpty) {
        // Calculate overall quality score
        final overallScore = channelQualities.values
            .map((q) => q.qualityScore)
            .reduce((a, b) => a + b) / channelQualities.length;
        
        // Create and emit quality assessment
        final assessment = OpticsQualityAssessment(
          channels: channelQualities,
          overallQualityScore: overallScore,
          timestamp: DateTime.now(),
          deviceId: deviceId,
        );
        
        _qualityController.add(assessment);
      }
    } catch (e) {
      // Silently handle errors to avoid breaking the main data stream
      print('OpticsQualityService error: $e');
    }
  }

  /// Assess quality for a single channel based on its signal characteristics
  OpticsChannelQuality? _assessChannelQuality(String deviceId, String channelName, List<double> values) {
    if (values.isEmpty) return null;
    
    // Store data in buffer for variance calculation
    _ensureBufferExists(deviceId, channelName);
    final buffer = _dataBuffers[deviceId]![channelName]!;
    
    // Add new values to buffer
    buffer.addAll(values);
    if (buffer.length > _bufferSize) {
      buffer.removeRange(0, buffer.length - _bufferSize);
    }
    
    // Calculate metrics
    final variance = _calculateVariance(buffer);
    final range = _calculateRange(buffer);
    final maxValue = buffer.reduce(max);
    final minValue = buffer.reduce(min);
    
    // Assess quality based on metrics
    final (qualityScore, reason) = _assessQuality(variance, range, maxValue, minValue);
    
    return OpticsChannelQuality(
      channel: channelName,
      qualityScore: qualityScore,
      reason: reason,
      timestamp: DateTime.now(),
      metadata: {
        'variance': variance,
        'range': range,
        'maxValue': maxValue,
        'minValue': minValue,
        'bufferSize': buffer.length,
      },
    );
  }

  /// Calculate variance of a list of values
  double _calculateVariance(List<double> values) {
    if (values.length < 2) return 0.0;
    
    final mean = values.reduce((a, b) => a + b) / values.length;
    final squaredDiffs = values.map((v) => (v - mean) * (v - mean));
    return squaredDiffs.reduce((a, b) => a + b) / (values.length - 1);
  }

  /// Calculate range of a list of values
  double _calculateRange(List<double> values) {
    if (values.isEmpty) return 0.0;
    return values.reduce(max) - values.reduce(min);
  }

  /// Assess quality based on calculated metrics
  (double, String) _assessQuality(double variance, double range, double maxValue, double minValue) {
    // Check for saturation (values too close to 0 or 1)
    if (maxValue > _saturationThreshold || minValue < (1.0 - _saturationThreshold)) {
      return (0.2, 'saturation');
    }
    
    // Check for low variance (poor signal quality)
    if (variance < _varianceThreshold) {
      return (0.4, 'noise');
    }
    
    // Check for low range (poor contact or weak signal)
    if (range < _rangeThreshold) {
      return (0.6, 'weak_signal');
    }
    
    // Good quality signal
    return (0.9, 'ok');
  }

  /// Ensure data buffer exists for a device/channel combination
  void _ensureBufferExists(String deviceId, String channelName) {
    _dataBuffers.putIfAbsent(deviceId, () => {});
    _dataBuffers[deviceId]!.putIfAbsent(channelName, () => []);
  }

  /// Clear stored data for a specific device
  void clearDeviceData(String deviceId) {
    _dataBuffers.remove(deviceId);
  }

  /// Clear all stored data
  void _clearStoredData() {
    _dataBuffers.clear();
  }

  /// Dispose of the service
  void dispose() {
    _clearStoredData();
    _qualityController.close();
  }
}
