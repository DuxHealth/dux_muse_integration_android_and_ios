# Listening to EEG Signals from Muse Devices

This tutorial provides a comprehensive guide to listening to EEG signals and EEG-derived data from Muse devices using the Dart API layer. You'll learn how to acquire raw EEG signals, monitor signal quality, and access advanced EEG-derived data like band powers and headband fit quality.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [EEG Signal Acquisition](#eeg-signal-acquisition)
4. [EEG Signal Quality Monitoring](#eeg-signal-quality-monitoring)
5. [EEG-Derived Data](#eeg-derived-data)
6. [Advanced Signal Processing](#advanced-signal-processing)
7. [Complete Example](#complete-example)
8. [Best Practices](#best-practices)

## Overview

The Muse SDK provides access to multiple types of EEG-related data:

- **Raw EEG Signals**: Direct electrical brain activity measurements from electrodes
- **Signal Quality Data**: Real-time electrode contact quality and headband fit assessment
- **EEG-Derived Data**: Processed signals including band powers, HSI precision, and filtered data

### Signal Types Available

| Signal Type | Description | Sampling Rate | Channels |
|-------------|-------------|---------------|----------|
| **EEG** | Raw electrical brain activity | 128-256 Hz | 4-8 channels |
| **IS_GOOD** | Electrode contact quality | ~1 Hz | Per-channel boolean |
| **HSI_PRECISION** | Headband fit quality | ~1 Hz | Per-channel precision level |
| **Band Powers** | Frequency domain analysis | ~10 Hz | Alpha, Beta, Delta, Gamma, Theta |
| **Artifacts** | Motion/blink detection | ~1 Hz | Blink, jaw clench, headband fit |

## Prerequisites

Before working with EEG signals, ensure you have:

1. **Connected Device**: A Muse device connected and ready
2. **Proper Preset**: A preset that supports EEG signals (see [Presets Tutorial](presets.md) for details)
3. **Initialized Controller**: MuseController initialized and ready

```dart
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

// Initialize the controller
final museController = MuseController.createDefault();
```

## EEG Signal Acquisition

### Starting EEG Signal Acquisition

To begin receiving raw EEG data from a connected device:

```dart
Future<void> startEegAcquisition(String deviceId) async {
  try {
    // Check if EEG is supported by current preset
    if (!museController.canStartSignal(deviceId, 'eeg')) {
      final error = museController.getUnsupportedSignalError(deviceId, 'eeg');
      print('Cannot start EEG: $error');
      return;
    }
    
    // Start EEG signal acquisition
    final bool success = await museController.startEeg(deviceId);
    
    if (success) {
      print('EEG signal acquisition started for device: $deviceId');
    } else {
      print('Failed to start EEG signal acquisition');
    }
  } catch (e) {
    print('Error starting EEG signal: $e');
  }
}
```

### Listening to Raw EEG Data

The Muse SDK provides multiple ways to listen to EEG data streams:

#### Using MuseController (Recommended for UI)

```dart
void setupEegDataListener() {
  // Listen to device signal states to track EEG activity
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      if (signalState.isEegActive) {
        print('Device $deviceId EEG: ${signalState.eegCount} packets received');
      }
    });
  });
}
```

#### Using MusePlatformChannel (For Raw Data Access)

```dart
void setupRawEegListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to raw EEG data packets
  channel.eegStreamFor(deviceId).listen((Map<String, dynamic> eegPacket) {
    final timestamp = eegPacket['timestamp'] as int;
    final payload = eegPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('EEG Data at ${DateTime.fromMillisecondsSinceEpoch(timestamp)}:');
    channels.forEach((channelName, value) {
      print('  $channelName: ${value}');
    });
  });
}
```

### EEG Data Structure

Raw EEG data packets have the following structure:

```dart
{
  'deviceId': 'MUSE-12345',
  'type': 'EEG',
  'payload': {
    'timestamp': 1234567890123,
    'channels': {
      'EEG1': 123.45,  // Left ear
      'EEG2': 234.56,  // Left forehead
      'EEG3': 345.67,  // Right forehead  
      'EEG4': 456.78,  // Right ear
      'AUX': 567.89    // Auxiliary channel (if available)
    }
  },
  'timestamp': 1234567890123
}
```

### Stopping EEG Signal Acquisition

```dart
Future<void> stopEegAcquisition(String deviceId) async {
  try {
    await museController.stopEeg(deviceId);
    print('EEG signal acquisition stopped for device: $deviceId');
  } catch (e) {
    print('Error stopping EEG signal: $e');
  }
}
```

## EEG Signal Quality Monitoring

### Electrode Contact Quality (IS_GOOD)

Monitor the quality of electrode contact with the scalp:

```dart
Future<void> startEegQualityMonitoring(String deviceId) async {
  try {
    final bool success = await museController.startEegQuality(deviceId);
    
    if (success) {
      print('EEG quality monitoring started for device: $deviceId');
    } else {
      print('Failed to start EEG quality monitoring');
    }
  } catch (e) {
    print('Error starting EEG quality monitoring: $e');
  }
}

void setupEegQualityListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to electrode contact quality data
  channel.eegQualityStreamFor(deviceId).listen((Map<String, dynamic> qualityPacket) {
    final payload = qualityPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('EEG Quality Assessment:');
    channels.forEach((channelName, isGood) {
      final status = isGood ? 'GOOD' : 'POOR';
      print('  $channelName: $status contact');
    });
  });
}
```

### Headband Fit Quality (HSI_PRECISION)

Monitor how well the headband fits on the user's head:

```dart
Future<void> startHsiPrecisionMonitoring(String deviceId) async {
  try {
    final bool success = await museController.startHsiPrecision(deviceId);
    
    if (success) {
      print('HSI precision monitoring started for device: $deviceId');
    } else {
      print('Failed to start HSI precision monitoring');
    }
  } catch (e) {
    print('Error starting HSI precision monitoring: $e');
  }
}

void setupHsiPrecisionListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to headband fit quality data
  channel.hsiPrecisionStreamFor(deviceId).listen((Map<String, dynamic> hsiPacket) {
    final payload = hsiPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('Headband Fit Quality:');
    channels.forEach((channelName, precision) {
      String fitQuality;
      switch (precision) {
        case 'good':
          fitQuality = 'GOOD FIT';
          break;
        case 'mediocre':
          fitQuality = 'MEDIOCRE FIT';
          break;
        case 'poor':
          fitQuality = 'POOR FIT';
          break;
        default:
          fitQuality = 'UNKNOWN';
      }
      print('  $channelName: $fitQuality');
    });
  });
}
```

### Artifacts Detection

Monitor for motion artifacts, blinks, and jaw clenching:

```dart
Future<void> startArtifactsDetection(String deviceId) async {
  try {
    final bool success = await museController.startArtifacts(deviceId);
    
    if (success) {
      print('Artifacts detection started for device: $deviceId');
    } else {
      print('Failed to start artifacts detection');
    }
  } catch (e) {
    print('Error starting artifacts detection: $e');
  }
}

void setupArtifactsListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to artifacts detection data
  channel.artifactsStreamFor(deviceId).listen((Map<String, dynamic> artifactsPacket) {
    final payload = artifactsPacket['payload'] as Map<String, dynamic>;
    
    print('Artifacts Detection:');
    print('  Headband on: ${payload['headbandOn']}');
    print('  Blink detected: ${payload['blink']}');
    print('  Jaw clench detected: ${payload['jawClench']}');
  });
}
```

## EEG-Derived Data

### Band Powers Analysis

Access frequency domain analysis of EEG signals:

```dart
Future<void> startBandPowersAnalysis(String deviceId) async {
  try {
    final bool success = await museController.startBandPowers(deviceId);
    
    if (success) {
      print('Band powers analysis started for device: $deviceId');
    } else {
      print('Failed to start band powers analysis');
    }
  } catch (e) {
    print('Error starting band powers analysis: $e');
  }
}

void setupBandPowersListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to band powers data
  channel.bandPowersStreamFor(deviceId).listen((Map<String, dynamic> bandPacket) {
    final type = bandPacket['type'] as String;
    final payload = bandPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('Band Powers - $type:');
    channels.forEach((channelName, power) {
      print('  $channelName: ${power.toStringAsFixed(3)}');
    });
  });
}
```

#### Available Band Power Types

| Band Type | Frequency Range | Description |
|-----------|----------------|-------------|
| **Alpha** | 7.5-13 Hz | Relaxed, meditative state |
| **Beta** | 13-30 Hz | Active concentration, alertness |
| **Delta** | 0.5-4 Hz | Deep sleep, unconsciousness |
| **Gamma** | 30-100 Hz | High-level cognitive processing |
| **Theta** | 4-8 Hz | Light sleep, creativity |

#### Band Power Variants

Each band type comes in three variants:

- **Absolute**: Raw power values (log scale, units in Bels)
- **Relative**: Percentage of total power across all bands
- **Score**: Normalized score (0-1) based on recent history

```dart
void analyzeBandPowers(Map<String, dynamic> bandPacket) {
  final type = bandPacket['type'] as String;
  final channels = bandPacket['payload']['channels'] as Map<String, dynamic>;
  
  if (type.contains('ALPHA')) {
    print('Alpha band analysis:');
    channels.forEach((channel, power) {
      if (type.contains('ABSOLUTE')) {
        print('  $channel: ${power} Bels (absolute)');
      } else if (type.contains('RELATIVE')) {
        print('  $channel: ${(power * 100).toStringAsFixed(1)}% (relative)');
      } else if (type.contains('SCORE')) {
        print('  $channel: ${(power * 100).toStringAsFixed(1)}% (score)');
      }
    });
  }
}
```

### Other EEG-Derived Data

Access filtered and processed EEG signals:

```dart
Future<void> startEegDerivedData(String deviceId) async {
  try {
    final bool success = await museController.startEegDerived(deviceId);
    
    if (success) {
      print('EEG-derived data acquisition started for device: $deviceId');
    } else {
      print('Failed to start EEG-derived data acquisition');
    }
  } catch (e) {
    print('Error starting EEG-derived data: $e');
  }
}

void setupEegDerivedListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to other EEG-derived data
  channel.eegDerivedStreamFor(deviceId).listen((Map<String, dynamic> derivedPacket) {
    final type = derivedPacket['type'] as String;
    final payload = derivedPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('EEG-Derived Data - $type:');
    channels.forEach((channelName, value) {
      print('  $channelName: ${value.toStringAsFixed(3)}');
    });
  });
}
```

#### Available EEG-Derived Types

| Type | Description |
|------|-------------|
| **NOTCH_FILTERED_EEG** | 60Hz noise-filtered EEG data |
| **VARIANCE_EEG** | Variance of raw EEG signals |
| **VARIANCE_NOTCH_FILTERED_EEG** | Variance of filtered EEG signals |

## Advanced Signal Processing

### Using the MuseData Model

For comprehensive data handling, use the `MuseData` model:

```dart
void processMuseData(MuseData data) {
  print('Processing data at ${data.timestamp}');
  
  // Access raw EEG data
  if (data.eegData != null) {
    print('Raw EEG data: ${data.eegData}');
  }
  
  // Access channel-based data
  if (data.channels != null) {
    data.channels!.forEach((channel, value) {
      print('$channel: $value');
    });
  }
  
  // Access quality information
  if (data.eegQuality != null) {
    print('EEG Quality: ${data.eegQuality}');
  }
  
  if (data.hsiPrecision != null) {
    print('HSI Precision: ${data.hsiPrecision}');
  }
  
  // Access band powers
  if (data.alphaBandPowers != null) {
    print('Alpha band powers: ${data.alphaBandPowers}');
  }
  
  if (data.betaBandPowers != null) {
    print('Beta band powers: ${data.betaBandPowers}');
  }
  
  // Check for artifacts
  if (data.isArtifact) {
    print('Warning: Artifact detected in this data sample');
  }
}
```

### Real-time Signal Quality Assessment

```dart
class EegQualityMonitor {
  final Map<String, List<bool>> _qualityHistory = {};
  final Map<String, List<HsiPrecision>> _hsiHistory = {};
  
  void updateQuality(String deviceId, Map<String, bool> eegQuality) {
    _qualityHistory.putIfAbsent(deviceId, () => []);
    _qualityHistory[deviceId]!.addAll(eegQuality.values);
    
    // Keep only last 100 samples
    if (_qualityHistory[deviceId]!.length > 100) {
      _qualityHistory[deviceId]!.removeRange(0, _qualityHistory[deviceId]!.length - 100);
    }
    
    // Calculate quality percentage
    final goodContacts = _qualityHistory[deviceId]!.where((quality) => quality).length;
    final totalContacts = _qualityHistory[deviceId]!.length;
    final qualityPercentage = (goodContacts / totalContacts) * 100;
    
    print('Device $deviceId EEG Quality: ${qualityPercentage.toStringAsFixed(1)}%');
  }
  
  void updateHsiPrecision(String deviceId, Map<String, HsiPrecision> hsiPrecision) {
    _hsiHistory.putIfAbsent(deviceId, () => []);
    _hsiHistory[deviceId]!.addAll(hsiPrecision.values);
    
    // Keep only last 50 samples
    if (_hsiHistory[deviceId]!.length > 50) {
      _hsiHistory[deviceId]!.removeRange(0, _hsiHistory[deviceId]!.length - 50);
    }
    
    // Calculate fit quality
    final goodFits = _hsiHistory[deviceId]!.where((precision) => precision == HsiPrecision.good).length;
    final totalFits = _hsiHistory[deviceId]!.length;
    final fitPercentage = (goodFits / totalFits) * 100;
    
    print('Device $deviceId Headband Fit: ${fitPercentage.toStringAsFixed(1)}%');
  }
}
```

## Complete Example

Here's a complete example that demonstrates all EEG signal capabilities:

```dart
import 'package:flutter/material.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

class EegSignalExample extends StatefulWidget {
  @override
  _EegSignalExampleState createState() => _EegSignalExampleState();
}

class _EegSignalExampleState extends State<EegSignalExample> {
  final MuseController _museController = MuseController.createDefault();
  final MusePlatformChannel _channel = MusePlatformChannel();
  final EegQualityMonitor _qualityMonitor = EegQualityMonitor();
  
  String? _connectedDeviceId;
  Map<String, DeviceSignalState> _deviceSignals = {};
  List<Map<String, dynamic>> _eegDataHistory = [];
  List<Map<String, dynamic>> _qualityHistory = [];
  List<Map<String, dynamic>> _bandPowersHistory = [];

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

    // Listen to raw EEG data
    if (_connectedDeviceId != null) {
      _channel.eegStreamFor(_connectedDeviceId!).listen((eegPacket) {
        setState(() {
          _eegDataHistory.add(eegPacket);
          if (_eegDataHistory.length > 100) {
            _eegDataHistory.removeAt(0);
          }
        });
      });

      // Listen to quality data
      _channel.eegQualityStreamFor(_connectedDeviceId!).listen((qualityPacket) {
        final channels = qualityPacket['payload']['channels'] as Map<String, dynamic>;
        final qualityMap = Map<String, bool>.from(channels);
        _qualityMonitor.updateQuality(_connectedDeviceId!, qualityMap);
        
        setState(() {
          _qualityHistory.add(qualityPacket);
          if (_qualityHistory.length > 50) {
            _qualityHistory.removeAt(0);
          }
        });
      });

      // Listen to HSI precision
      _channel.hsiPrecisionStreamFor(_connectedDeviceId!).listen((hsiPacket) {
        final channels = hsiPacket['payload']['channels'] as Map<String, dynamic>;
        final hsiMap = Map<String, HsiPrecision>.fromEntries(
          channels.entries.map((e) => MapEntry(e.key, HsiPrecision.fromValue(e.value)))
        );
        _qualityMonitor.updateHsiPrecision(_connectedDeviceId!, hsiMap);
      });

      // Listen to band powers
      _channel.bandPowersStreamFor(_connectedDeviceId!).listen((bandPacket) {
        setState(() {
          _bandPowersHistory.add(bandPacket);
          if (_bandPowersHistory.length > 50) {
            _bandPowersHistory.removeAt(0);
          }
        });
      });
    }
  }

  Future<void> _startEegAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    // Start all EEG-related data streams
    await _museController.startEeg(_connectedDeviceId!);
    await _museController.startEegQuality(_connectedDeviceId!);
    await _museController.startHsiPrecision(_connectedDeviceId!);
    await _museController.startArtifacts(_connectedDeviceId!);
    await _museController.startBandPowers(_connectedDeviceId!);
    await _museController.startEegDerived(_connectedDeviceId!);
  }

  Future<void> _stopEegAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    // Stop all EEG-related data streams
    await _museController.stopEeg(_connectedDeviceId!);
    await _museController.stopEegQuality(_connectedDeviceId!);
    await _museController.stopHsiPrecision(_connectedDeviceId!);
    await _museController.stopArtifacts(_connectedDeviceId!);
    await _museController.stopBandPowers(_connectedDeviceId!);
    await _museController.stopEegDerived(_connectedDeviceId!);
  }

  @override
  Widget build(BuildContext context) {
    final signalState = _connectedDeviceId != null ? _deviceSignals[_connectedDeviceId!] : null;
    final isEegActive = signalState?.isEegActive ?? false;

    return Scaffold(
      appBar: AppBar(title: Text('EEG Signal Example')),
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
                    Text('EEG Signal Controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: isEegActive ? _stopEegAcquisition : _startEegAcquisition,
                      child: Text(isEegActive ? 'Stop EEG Acquisition' : 'Start EEG Acquisition'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isEegActive ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    if (signalState != null) ...[
                      SizedBox(height: 8),
                      Text('EEG Packets: ${signalState.eegCount}'),
                      Text('Quality Packets: ${signalState.eegQualityCount}'),
                      Text('HSI Packets: ${signalState.hsiPrecisionCount}'),
                      Text('Band Powers Packets: ${signalState.bandPowersCount}'),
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
                  // EEG Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Raw EEG Data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _eegDataHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _eegDataHistory[_eegDataHistory.length - 1 - index];
                                  final channels = packet['payload']['channels'] as Map<String, dynamic>;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Time: ${DateTime.fromMillisecondsSinceEpoch(packet['timestamp'])}'),
                                          ...channels.entries.map((entry) => 
                                            Text('${entry.key}: ${entry.value.toStringAsFixed(2)}')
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
                  
                  // Quality Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Signal Quality', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _qualityHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _qualityHistory[_qualityHistory.length - 1 - index];
                                  final channels = packet['payload']['channels'] as Map<String, dynamic>;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Time: ${DateTime.fromMillisecondsSinceEpoch(packet['timestamp'])}'),
                                          ...channels.entries.map((entry) => 
                                            Text('${entry.key}: ${entry.value ? 'GOOD' : 'POOR'}')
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
                  
                  // Band Powers
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Band Powers', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _bandPowersHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _bandPowersHistory[_bandPowersHistory.length - 1 - index];
                                  final type = packet['type'] as String;
                                  final channels = packet['payload']['channels'] as Map<String, dynamic>;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('$type', style: TextStyle(fontWeight: FontWeight.bold)),
                                          Text('Time: ${DateTime.fromMillisecondsSinceEpoch(packet['timestamp'])}'),
                                          ...channels.entries.map((entry) => 
                                            Text('${entry.key}: ${entry.value.toStringAsFixed(3)}')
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
Future<void> startEegSafely(String deviceId) async {
  if (!museController.canStartSignal(deviceId, 'eeg')) {
    final error = museController.getUnsupportedSignalError(deviceId, 'eeg');
    print('Cannot start EEG: $error');
    return;
  }
  
  await museController.startEeg(deviceId);
}
```

### 2. Monitor Signal Quality Continuously

```dart
void setupQualityMonitoring(String deviceId) {
  // Start quality monitoring before or alongside EEG acquisition
  museController.startEegQuality(deviceId);
  museController.startHsiPrecision(deviceId);
  museController.startArtifacts(deviceId);
}
```

### 3. Handle Data Rate Appropriately

```dart
class EegDataProcessor {
  final int _maxHistorySize = 1000;
  final List<Map<String, dynamic>> _dataBuffer = [];
  
  void processEegData(Map<String, dynamic> eegPacket) {
    _dataBuffer.add(eegPacket);
    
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
    // Perform analysis, filtering, or storage
  }
}
```

### 4. Use Appropriate Data Types

```dart
void analyzeBandPowers(Map<String, dynamic> bandPacket) {
  final type = bandPacket['type'] as String;
  final channels = bandPacket['payload']['channels'] as Map<String, dynamic>;
  
  // Convert to appropriate data types
  final channelValues = channels.map((key, value) => 
    MapEntry(key, (value as num).toDouble())
  );
  
  // Perform analysis
  if (type.contains('ALPHA_ABSOLUTE')) {
    _analyzeAlphaPower(channelValues);
  }
}
```

### 5. Clean Up Resources

```dart
@override
void dispose() {
  // Stop all signal acquisition
  if (_connectedDeviceId != null) {
    _stopEegAcquisition();
  }
  
  // Dispose controllers
  _museController.dispose();
  super.dispose();
}
```

## Summary

This tutorial covered the complete EEG signal handling capabilities of the Muse SDK Dart API:

1. **Raw EEG Signal Acquisition**: Start/stop EEG data streaming and listen to real-time brain activity
2. **Signal Quality Monitoring**: Monitor electrode contact quality, headband fit, and artifacts
3. **EEG-Derived Data**: Access band powers, filtered signals, and other processed data
4. **Advanced Processing**: Use the MuseData model for comprehensive data handling
5. **Best Practices**: Follow recommended patterns for robust EEG applications

The Muse SDK provides a powerful platform for EEG signal acquisition and analysis. By following these patterns and best practices, you can build reliable applications that effectively capture and process brain activity data from Muse devices.

For information about device presets and signal configuration, see the [Presets Tutorial](presets.md).
