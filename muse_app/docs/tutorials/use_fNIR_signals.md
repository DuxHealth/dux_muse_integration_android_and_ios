# Listening to fNIR/Optics Signals from Muse Devices

This tutorial provides a comprehensive guide to listening to fNIR (functional Near-Infrared Spectroscopy) and Optics signals from Muse devices using the Dart API layer. You'll learn how to acquire raw optics data, monitor signal quality, and understand the differences between device models for optics signal acquisition.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [fNIR/Optics Signal Acquisition](#fnir-optics-signal-acquisition)
4. [fNIR/Optics Signal Quality Monitoring](#fnir-optics-signal-quality-monitoring)
5. [Device-Specific Considerations](#device-specific-considerations)
6. [Complete Example](#complete-example)
7. [Best Practices](#best-practices)

## Overview

fNIR (functional Near-Infrared Spectroscopy) is a non-invasive optical technique used to measure blood oxygenation and hemodynamic changes in the brain. Muse devices refer to this as "Optics" in their SDK, and it provides valuable insights into brain activity through optical measurements.

### fNIR/Optics Signal Types Available

| Signal Type | Description | Sampling Rate | Channels |
|-------------|-------------|---------------|----------|
| **OPTICS** | Raw fNIRS/optics data | 64 Hz | OPTICS1, OPTICS2, OPTICS3, OPTICS4+ |
| **ARTIFACTS** | Headband fit and motion artifacts | ~1 Hz | headbandOn, blink, jawClench |
| **Derived Quality** | Advanced optics quality metrics | Variable | Per-channel quality scores |

### Optics Channels Explained

The number and type of optics channels depend on the device model and preset:

- **OPTICS1, OPTICS2, OPTICS3, OPTICS4**: Primary optical measurement channels
- **Additional channels**: Some presets may provide more optics channels
- **Channel availability**: Varies by device model and selected preset

## Prerequisites

Before working with fNIR/Optics signals, ensure you have:

1. **Connected Device**: A Muse device connected and ready
2. **Proper Preset**: A preset that supports fNIR/Optics signals (see [Presets Tutorial](presets.md) for details)
3. **Initialized Controller**: MuseController initialized and ready

```dart
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

// Initialize the controller
final museController = MuseController.createDefault();
```

## fNIR/Optics Signal Acquisition

### Starting fNIR/Optics Signal Acquisition

To begin receiving raw optics data from a connected device:

```dart
Future<void> startFnirAcquisition(String deviceId) async {
  try {
    // Check if fNIR/Optics is supported by current preset
    if (!museController.canStartSignal(deviceId, 'optics')) {
      final error = museController.getUnsupportedSignalError(deviceId, 'optics');
      print('Cannot start fNIR/Optics: $error');
      return;
    }
    
    // Start fNIR/Optics signal acquisition
    final bool success = await museController.startFnir(deviceId);
    
    if (success) {
      print('fNIR/Optics signal acquisition started for device: $deviceId');
    } else {
      print('Failed to start fNIR/Optics signal acquisition');
    }
  } catch (e) {
    print('Error starting fNIR/Optics signal: $e');
  }
}
```

### Listening to Raw fNIR/Optics Data

The Muse SDK provides multiple ways to listen to optics data streams:

#### Using MuseController (Recommended for UI)

```dart
void setupFnirDataListener() {
  // Listen to device signal states to track fNIR/Optics activity
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      if (signalState.isFnirActive) {
        print('Device $deviceId fNIR/Optics: ${signalState.fnirCount} packets received');
      }
    });
  });
}
```

#### Using MusePlatformChannel (For Raw Data Access)

```dart
void setupRawFnirListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to raw fNIR/Optics data packets
  channel.fnirStreamFor(deviceId).listen((Map<String, dynamic> opticsPacket) {
    final timestamp = opticsPacket['timestamp'] as int;
    final payload = opticsPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('fNIR/Optics Data at ${DateTime.fromMillisecondsSinceEpoch(timestamp)}:');
    channels.forEach((channelName, value) {
      print('  $channelName: ${value}');
    });
  });
}
```

### fNIR/Optics Data Structure

Raw optics data packets have the following structure:

```dart
{
  'deviceId': 'MUSE-12345',
  'type': 'OPTICS',
  'payload': {
    'timestamp': 1234567890123,
    'channels': {
      'OPTICS1': 0.123,  // Optical measurement value
      'OPTICS2': 0.234,  // Optical measurement value
      'OPTICS3': 0.345,  // Optical measurement value
      'OPTICS4': 0.456   // Optical measurement value
    }
  },
  'timestamp': 1234567890123
}
```

### Stopping fNIR/Optics Signal Acquisition

```dart
Future<void> stopFnirAcquisition(String deviceId) async {
  try {
    await museController.stopFnir(deviceId);
    print('fNIR/Optics signal acquisition stopped for device: $deviceId');
  } catch (e) {
    print('Error stopping fNIR/Optics signal: $e');
  }
}
```

## fNIR/Optics Signal Quality Monitoring

### Basic Quality Monitoring (ARTIFACTS)

Monitor headband fit and motion artifacts:

```dart
void setupFnirQualityListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to artifacts data (headband fit, blink, jaw clench)
  channel.artifactsStreamFor(deviceId).listen((Map<String, dynamic> artifactsPacket) {
    final payload = artifactsPacket['payload'] as Map<String, dynamic>;
    
    final headbandOn = payload['headbandOn'] as bool;
    final blink = payload['blink'] as bool;
    final jawClench = payload['jawClench'] as bool;
    
    print('fNIR/Optics Quality Assessment:');
    print('  Headband Fit: ${headbandOn ? 'GOOD' : 'POOR'}');
    print('  Blink Detected: ${blink ? 'YES' : 'NO'}');
    print('  Jaw Clench: ${jawClench ? 'YES' : 'NO'}');
  });
}
```

### Advanced Quality Monitoring (Derived Quality)

Enable advanced optics quality metrics based on signal analysis:

```dart
void setupAdvancedFnirQualityMonitoring(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Enable derived optics quality metrics
  channel.enableDerivedOpticsQuality();
  
  // Listen to derived quality assessments
  channel.derivedOpticsQualityStreamFor(deviceId).listen((qualityAssessment) {
    print('Advanced fNIR/Optics Quality Assessment:');
    print('  Overall Quality Score: ${(qualityAssessment.overallQualityScore * 100).toStringAsFixed(1)}%');
    
    qualityAssessment.channels.forEach((channelName, quality) {
      print('  $channelName: ${(quality.qualityScore * 100).toStringAsFixed(1)}% - ${quality.reason}');
    });
  });
}
```

### Comprehensive fNIR/Optics Quality Monitoring

```dart
class FnirQualityMonitor {
  final Map<String, List<bool>> _headbandFitHistory = {};
  final Map<String, List<Map<String, dynamic>>> _derivedQualityHistory = {};
  
  void updateHeadbandFit(String deviceId, bool headbandOn) {
    _headbandFitHistory.putIfAbsent(deviceId, () => []);
    _headbandFitHistory[deviceId]!.add(headbandOn);
    
    // Keep only last 100 samples
    if (_headbandFitHistory[deviceId]!.length > 100) {
      _headbandFitHistory[deviceId]!.removeRange(0, _headbandFitHistory[deviceId]!.length - 100);
    }
    
    // Calculate headband fit percentage
    final goodFit = _headbandFitHistory[deviceId]!.where((fit) => fit).length;
    final totalFit = _headbandFitHistory[deviceId]!.length;
    final fitPercentage = (goodFit / totalFit) * 100;
    
    print('Device $deviceId Headband Fit: ${fitPercentage.toStringAsFixed(1)}%');
  }
  
  void updateDerivedQuality(String deviceId, Map<String, dynamic> qualityData) {
    _derivedQualityHistory.putIfAbsent(deviceId, () => []);
    _derivedQualityHistory[deviceId]!.add(qualityData);
    
    // Keep only last 50 samples
    if (_derivedQualityHistory[deviceId]!.length > 50) {
      _derivedQualityHistory[deviceId]!.removeRange(0, _derivedQualityHistory[deviceId]!.length - 50);
    }
    
    // Analyze quality trends
    _analyzeQualityTrends(deviceId);
  }
  
  void _analyzeQualityTrends(String deviceId) {
    final recentQuality = _derivedQualityHistory[deviceId]!.takeLast(10);
    final averageQuality = recentQuality
        .map((q) => q['overallQualityScore'] as double)
        .reduce((a, b) => a + b) / recentQuality.length;
    
    print('Device $deviceId Recent Average Quality: ${(averageQuality * 100).toStringAsFixed(1)}%');
  }
}
```

## Device-Specific Considerations

### MU_05 (MuseS-A08C) Devices

MU_05 devices support both fNIR/Optics and dedicated PPG sensors:

```dart
void setupMu05FnirHandling(String deviceId) {
  final channel = MusePlatformChannel();
  
  // MU_05 devices support direct fNIR/Optics acquisition
  channel.fnirStreamFor(deviceId).listen((opticsPacket) {
    final channels = opticsPacket['payload']['channels'] as Map<String, dynamic>;
    
    // MU_05 provides direct optics measurements
    print('MU_05 fNIR/Optics Data:');
    channels.forEach((channelName, value) {
      print('  $channelName: $value');
    });
  });
  
  // MU_05 also supports dedicated PPG sensors
  channel.ppgStreamFor(deviceId).listen((ppgPacket) {
    final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
    print('MU_05 Direct PPG - IR: ${channels['IR']}, RED: ${channels['RED']}');
  });
}
```

### MS_03 (MuseS-C378) Devices

MS_03 devices use optics (fNIRS) as the primary source for both fNIR and PPG data:

```dart
void setupMs03FnirHandling(String deviceId) {
  final channel = MusePlatformChannel();
  
  // MS_03 devices use optics for both fNIR and PPG derivation
  channel.fnirStreamFor(deviceId).listen((opticsPacket) {
    final channels = opticsPacket['payload']['channels'] as Map<String, dynamic>;
    
    // MS_03 optics data is used for both fNIR analysis and PPG derivation
    print('MS_03 Optics Data (fNIR + PPG source):');
    channels.forEach((channelName, value) {
      print('  $channelName: $value');
    });
  });
  
  // PPG stream contains data derived from optics
  channel.ppgStreamFor(deviceId).listen((ppgPacket) {
    final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
    
    // This PPG data is derived from optics on MS_03
    print('MS_03 Derived PPG from Optics - IR: ${channels['IR']}, RED: ${channels['RED']}');
  });
}

Future<void> startMs03OpticsAcquisition(String deviceId) async {
  // For MS_03, start optics first (this enables both fNIR and PPG)
  await museController.startFnir(deviceId);
  
  // Optionally start PPG for derived heart rate data
  if (museController.canStartSignal(deviceId, 'ppg')) {
    await museController.startPpg(deviceId);
  }
}
```

### Device Detection and Handling

```dart
void setupDeviceSpecificFnirHandling(String deviceId) {
  // Get device information to determine handling approach
  museController.devices$.listen((devices) {
    final device = devices.firstWhere((d) => d.id == deviceId);
    
    if (device.model != null) {
      switch (device.model) {
        case 'MU_05':
          print('Using direct fNIR/Optics + dedicated PPG for MU_05');
          setupMu05FnirHandling(deviceId);
          break;
        case 'MS_03':
          print('Using optics-derived fNIR and PPG for MS_03');
          setupMs03FnirHandling(deviceId);
          break;
        default:
          print('Unknown device model: ${device.model}');
      }
    }
  });
}
```

## Complete Example

Here's a complete example that demonstrates all fNIR/Optics signal capabilities:

```dart
import 'package:flutter/material.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

class FnirSignalExample extends StatefulWidget {
  @override
  _FnirSignalExampleState createState() => _FnirSignalExampleState();
}

class _FnirSignalExampleState extends State<FnirSignalExample> {
  final MuseController _museController = MuseController.createDefault();
  final MusePlatformChannel _channel = MusePlatformChannel();
  final FnirQualityMonitor _qualityMonitor = FnirQualityMonitor();
  
  String? _connectedDeviceId;
  Map<String, DeviceSignalState> _deviceSignals = {};
  List<Map<String, dynamic>> _opticsDataHistory = [];
  List<Map<String, dynamic>> _artifactsHistory = [];
  List<Map<String, dynamic>> _derivedQualityHistory = [];

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    // Listen to device signal states
    _museController.signals$.listen((signals) {
      setState(() {
        _deviceSignals = signals;
      });
    });

    // Listen to raw optics data
    if (_connectedDeviceId != null) {
      _channel.fnirStreamFor(_connectedDeviceId!).listen((opticsPacket) {
        setState(() {
          _opticsDataHistory.add(opticsPacket);
          if (_opticsDataHistory.length > 100) {
            _opticsDataHistory.removeAt(0);
          }
        });
      });

      // Listen to artifacts data
      _channel.artifactsStreamFor(_connectedDeviceId!).listen((artifactsPacket) {
        final payload = artifactsPacket['payload'] as Map<String, dynamic>;
        _qualityMonitor.updateHeadbandFit(_connectedDeviceId!, payload['headbandOn'] as bool);
        
        setState(() {
          _artifactsHistory.add(artifactsPacket);
          if (_artifactsHistory.length > 50) {
            _artifactsHistory.removeAt(0);
          }
        });
      });

      // Listen to derived quality data
      _channel.derivedOpticsQualityStreamFor(_connectedDeviceId!).listen((qualityAssessment) {
        final qualityData = {
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'overallQualityScore': qualityAssessment.overallQualityScore,
          'channels': qualityAssessment.channels.map((k, v) => MapEntry(k, {
            'qualityScore': v.qualityScore,
            'reason': v.reason,
          })),
        };
        
        _qualityMonitor.updateDerivedQuality(_connectedDeviceId!, qualityData);
        
        setState(() {
          _derivedQualityHistory.add(qualityData);
          if (_derivedQualityHistory.length > 50) {
            _derivedQualityHistory.removeAt(0);
          }
        });
      });
    }
  }

  Future<void> _startFnirAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    // Start fNIR/Optics signal acquisition
    await _museController.startFnir(_connectedDeviceId!);
    
    // Enable derived quality metrics
    _channel.enableDerivedOpticsQuality();
  }

  Future<void> _stopFnirAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    // Stop fNIR/Optics signal acquisition
    await _museController.stopFnir(_connectedDeviceId!);
  }

  @override
  Widget build(BuildContext context) {
    final signalState = _connectedDeviceId != null ? _deviceSignals[_connectedDeviceId!] : null;
    final isFnirActive = signalState?.isFnirActive ?? false;

    return Scaffold(
      appBar: AppBar(title: Text('fNIR/Optics Signal Example')),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Control Panel
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text('fNIR/Optics Signal Controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: isFnirActive ? _stopFnirAcquisition : _startFnirAcquisition,
                      child: Text(isFnirActive ? 'Stop fNIR Acquisition' : 'Start fNIR Acquisition'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isFnirActive ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    if (signalState != null) ...[
                      SizedBox(height: 8),
                      Text('Optics Packets: ${signalState.fnirCount}'),
                    ],
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 16),
            
            // Data Display
            Expanded(
              child: Row(
                children: [
                  // Optics Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Raw Optics Data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _opticsDataHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _opticsDataHistory[_opticsDataHistory.length - 1 - index];
                                  final channels = packet['payload']['channels'] as Map<String, dynamic>;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Time: ${DateTime.fromMillisecondsSinceEpoch(packet['timestamp'])}'),
                                          ...channels.entries.map((entry) => 
                                            Text('${entry.key}: ${entry.value?.toStringAsFixed(3) ?? 'N/A'}')
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  SizedBox(width: 16),
                  
                  // Artifacts Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Artifacts Detection', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _artifactsHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _artifactsHistory[_artifactsHistory.length - 1 - index];
                                  final payload = packet['payload'] as Map<String, dynamic>;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Time: ${DateTime.fromMillisecondsSinceEpoch(packet['timestamp'])}'),
                                          Text('Headband: ${payload['headbandOn'] ? 'GOOD' : 'POOR'}'),
                                          Text('Blink: ${payload['blink'] ? 'YES' : 'NO'}'),
                                          Text('Jaw Clench: ${payload['jawClench'] ? 'YES' : 'NO'}'),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  SizedBox(width: 16),
                  
                  // Derived Quality Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Derived Quality', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _derivedQualityHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _derivedQualityHistory[_derivedQualityHistory.length - 1 - index];
                                  final channels = packet['channels'] as Map<String, dynamic>;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Overall: ${(packet['overallQualityScore'] * 100).toStringAsFixed(1)}%'),
                                          ...channels.entries.map((entry) => 
                                            Text('${entry.key}: ${(entry.value['qualityScore'] * 100).toStringAsFixed(1)}% - ${entry.value['reason']}')
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _museController.dispose();
    super.dispose();
  }
}
```

## Best Practices

### 1. Always Check Signal Support

```dart
Future<void> startFnirSafely(String deviceId) async {
  if (!museController.canStartSignal(deviceId, 'optics')) {
    final error = museController.getUnsupportedSignalError(deviceId, 'optics');
    print('Cannot start fNIR/Optics: $error');
    return;
  }
  
  await museController.startFnir(deviceId);
}
```

### 2. Handle Device-Specific Requirements

```dart
Future<void> startOpticsWithDeviceHandling(String deviceId) async {
  // Get device model to determine approach
  final devices = await museController.devices$.first;
  final device = devices.firstWhere((d) => d.id == deviceId);
  
  if (device.model == 'MS_03') {
    // MS_03 uses optics for both fNIR and PPG derivation
    await museController.startFnir(deviceId);
    
    // Optionally start PPG for heart rate data derived from optics
    if (museController.canStartSignal(deviceId, 'ppg')) {
      await museController.startPpg(deviceId);
    }
  } else {
    // MU_05 supports direct fNIR/Optics acquisition
    await museController.startFnir(deviceId);
  }
}
```

### 3. Monitor Signal Quality Continuously

```dart
void setupComprehensiveFnirMonitoring(String deviceId) {
  // Start basic quality monitoring
  // Note: Artifacts monitoring is automatic when fNIR is started
  
  // Enable advanced quality metrics
  final channel = MusePlatformChannel();
  channel.enableDerivedOpticsQuality();
}
```

### 4. Handle Data Rate Appropriately

```dart
class FnirDataProcessor {
  final int _maxHistorySize = 1000;
  final List<Map<String, dynamic>> _dataBuffer = [];
  
  void processOpticsData(Map<String, dynamic> opticsPacket) {
    _dataBuffer.add(opticsPacket);
    
    // Prevent memory overflow
    if (_dataBuffer.length > _maxHistorySize) {
      _dataBuffer.removeAt(0);
    }
    
    // Process data in batches for better performance
    if (_dataBuffer.length % 100 == 0) {
      _processBatch();
    }
  }
  
  void _processBatch() {
    // Process the last 100 samples
    final batch = _dataBuffer.sublist(_dataBuffer.length - 100);
    // Perform hemodynamic analysis, filtering, or storage
  }
}
```

### 5. Use Appropriate Data Types

```dart
void analyzeOpticsData(Map<String, dynamic> opticsPacket) {
  final channels = opticsPacket['payload']['channels'] as Map<String, dynamic>;
  
  // Convert to appropriate data types
  final opticsValues = channels.map((channelName, value) => 
    MapEntry(channelName, (value as num).toDouble())
  );
  
  // Perform hemodynamic analysis
  _calculateHemodynamicChanges(opticsValues);
}
```

### 6. Clean Up Resources

```dart
@override
void dispose() {
  // Stop all fNIR/Optics signal acquisition
  if (_connectedDeviceId != null) {
    _stopFnirAcquisition();
  }
  
  // Dispose controllers
  _museController.dispose();
  super.dispose();
}
```

## Summary

This tutorial covered the complete fNIR/Optics signal handling capabilities of the Muse SDK Dart API:

1. **Raw fNIR/Optics Signal Acquisition**: Start/stop optics data streaming and listen to real-time hemodynamic data
2. **Signal Quality Monitoring**: Monitor headband fit, motion artifacts, and advanced derived quality metrics
3. **Device-Specific Handling**: Different approaches for MU_05 (direct + dedicated PPG) vs MS_03 (optics-derived everything)
4. **Advanced Processing**: Use quality monitoring and data processing for robust hemodynamic analysis
5. **Best Practices**: Follow recommended patterns for reliable fNIR/Optics applications

### Key Differences Between Device Models

- **MU_05 (MuseS-A08C)**: Direct fNIR/Optics acquisition with dedicated PPG sensors
- **MS_03 (MuseS-C378)**: fNIR/Optics as primary source, with PPG derived from optics data

### Important Note for MS_03 Devices

On MS_03 devices, Muse refers to the technology as "Optics" rather than "fNIR", and both fNIR analysis and PPG heart rate detection are derived from the same optical data stream. This means you need to start the optics signal first, and then optionally start PPG for heart rate data derived from the optics.

The Muse SDK provides a powerful platform for fNIR/Optics signal acquisition and hemodynamic analysis. By following these patterns and best practices, you can build reliable applications that effectively capture and process optical brain activity data from Muse devices.

For information about device presets and signal configuration, see the [Presets Tutorial](presets.md).
