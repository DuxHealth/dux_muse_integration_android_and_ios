# Listening to PPG Signals from Muse Devices

This tutorial provides a comprehensive guide to listening to PPG (Photoplethysmography) signals and PPG-derived data from Muse devices using the Dart API layer. You'll learn how to acquire raw PPG signals, monitor signal quality, and understand the differences between device models for PPG signal acquisition.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [PPG Signal Acquisition](#ppg-signal-acquisition)
4. [PPG Signal Quality Monitoring](#ppg-signal-quality-monitoring)
5. [Device-Specific Considerations](#device-specific-considerations)
6. [Complete Example](#complete-example)
7. [Best Practices](#best-practices)

## Overview

PPG (Photoplethysmography) is a non-invasive optical technique used to measure blood volume changes in microvascular tissue. Muse devices use PPG sensors to detect heart rate and pulse patterns by measuring light absorption changes in blood vessels.

### PPG Signal Types Available

| Signal Type | Description | Sampling Rate | Channels |
|-------------|-------------|---------------|----------|
| **PPG** | Raw photoplethysmography data | 64 Hz | IR, RED, AMBIENT |
| **IS_PPG_GOOD** | PPG signal quality assessment | ~1 Hz | Per-channel boolean |
| **IS_HEART_GOOD** | Heart rate signal quality | ~1 Hz | Single boolean |

### PPG Channels Explained

- **IR (Infrared)**: Infrared light measurement for blood volume detection
- **RED**: Red light measurement for oxygen saturation analysis
- **AMBIENT**: Ambient light measurement for noise compensation

## Prerequisites

Before working with PPG signals, ensure you have:

1. **Connected Device**: A Muse device connected and ready
2. **Proper Preset**: A preset that supports PPG signals (see [Presets Tutorial](presets.md) for details)
3. **Initialized Controller**: MuseController initialized and ready

```dart
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

// Initialize the controller
final museController = MuseController.createDefault();
```

## PPG Signal Acquisition

### Starting PPG Signal Acquisition

To begin receiving raw PPG data from a connected device:

```dart
Future<void> startPpgAcquisition(String deviceId) async {
  try {
    // Check if PPG is supported by current preset
    if (!museController.canStartSignal(deviceId, 'ppg')) {
      final error = museController.getUnsupportedSignalError(deviceId, 'ppg');
      print('Cannot start PPG: $error');
      return;
    }
    
    // Start PPG signal acquisition
    final bool success = await museController.startPpg(deviceId);
    
    if (success) {
      print('PPG signal acquisition started for device: $deviceId');
    } else {
      print('Failed to start PPG signal acquisition');
    }
  } catch (e) {
    print('Error starting PPG signal: $e');
  }
}
```

### Listening to Raw PPG Data

The Muse SDK provides multiple ways to listen to PPG data streams:

#### Using MuseController (Recommended for UI)

```dart
void setupPpgDataListener() {
  // Listen to device signal states to track PPG activity
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      if (signalState.isPpgActive) {
        print('Device $deviceId PPG: ${signalState.ppgCount} packets received');
      }
    });
  });
}
```

#### Using MusePlatformChannel (For Raw Data Access)

```dart
void setupRawPpgListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to raw PPG data packets
  channel.ppgStreamFor(deviceId).listen((Map<String, dynamic> ppgPacket) {
    final timestamp = ppgPacket['timestamp'] as int;
    final payload = ppgPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('PPG Data at ${DateTime.fromMillisecondsSinceEpoch(timestamp)}:');
    channels.forEach((channelName, value) {
      print('  $channelName: ${value}');
    });
  });
}
```

### PPG Data Structure

Raw PPG data packets have the following structure:

```dart
{
  'deviceId': 'MUSE-12345',
  'type': 'PPG',
  'payload': {
    'timestamp': 1234567890123,
    'channels': {
      'IR': 123.45,           // Infrared light measurement
      'RED': 234.56,          // Red light measurement
      'AMBIENT': 345.67,      // Ambient light measurement
      'IR_microamps': 12.34,  // IR converted to microamps
      'RED_microamps': 23.45, // RED converted to microamps
      'AMBIENT_microamps': 34.56 // AMBIENT converted to microamps
    }
  },
  'timestamp': 1234567890123
}
```

### Stopping PPG Signal Acquisition

```dart
Future<void> stopPpgAcquisition(String deviceId) async {
  try {
    await museController.stopPpg(deviceId);
    print('PPG signal acquisition stopped for device: $deviceId');
  } catch (e) {
    print('Error stopping PPG signal: $e');
  }
}
```

## PPG Signal Quality Monitoring

### PPG Signal Quality (IS_PPG_GOOD)

Monitor the quality of individual PPG channels:

```dart
Future<void> startPpgQualityMonitoring(String deviceId) async {
  try {
    final bool success = await museController.startPpgQuality(deviceId);
    
    if (success) {
      print('PPG quality monitoring started for device: $deviceId');
    } else {
      print('Failed to start PPG quality monitoring');
    }
  } catch (e) {
    print('Error starting PPG quality monitoring: $e');
  }
}

void setupPpgQualityListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to PPG signal quality data
  channel.ppgQualityStreamFor(deviceId).listen((Map<String, dynamic> qualityPacket) {
    final payload = qualityPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('PPG Quality Assessment:');
    channels.forEach((channelName, isGood) {
      final status = isGood ? 'GOOD' : 'POOR';
      print('  $channelName: $status signal quality');
    });
  });
}
```

### Heart Rate Quality (IS_HEART_GOOD)

Monitor the overall quality of heart rate detection:

```dart
Future<void> startHeartQualityMonitoring(String deviceId) async {
  try {
    final bool success = await museController.startHeartQuality(deviceId);
    
    if (success) {
      print('Heart rate quality monitoring started for device: $deviceId');
    } else {
      print('Failed to start heart rate quality monitoring');
    }
  } catch (e) {
    print('Error starting heart rate quality monitoring: $e');
  }
}

void setupHeartQualityListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to heart rate quality data
  channel.heartQualityStreamFor(deviceId).listen((Map<String, dynamic> heartPacket) {
    final payload = heartPacket['payload'] as Map<String, dynamic>;
    final channels = payload['channels'] as Map<String, dynamic>;
    
    print('Heart Rate Quality:');
    channels.forEach((channelName, isGood) {
      final status = isGood ? 'GOOD' : 'POOR';
      print('  $channelName: $status heart rate detection');
    });
  });
}
```

### Comprehensive PPG Quality Monitoring

```dart
class PpgQualityMonitor {
  final Map<String, List<bool>> _ppgQualityHistory = {};
  final Map<String, List<bool>> _heartQualityHistory = {};
  
  void updatePpgQuality(String deviceId, Map<String, bool> ppgQuality) {
    _ppgQualityHistory.putIfAbsent(deviceId, () => []);
    
    // Track each channel separately
    ppgQuality.forEach((channel, isGood) {
      _ppgQualityHistory[deviceId]!.add(isGood);
    });
    
    // Keep only last 100 samples
    if (_ppgQualityHistory[deviceId]!.length > 100) {
      _ppgQualityHistory[deviceId]!.removeRange(0, _ppgQualityHistory[deviceId]!.length - 100);
    }
    
    // Calculate overall quality percentage
    final goodSignals = _ppgQualityHistory[deviceId]!.where((quality) => quality).length;
    final totalSignals = _ppgQualityHistory[deviceId]!.length;
    final qualityPercentage = (goodSignals / totalSignals) * 100;
    
    print('Device $deviceId PPG Quality: ${qualityPercentage.toStringAsFixed(1)}%');
  }
  
  void updateHeartQuality(String deviceId, bool heartQuality) {
    _heartQualityHistory.putIfAbsent(deviceId, () => []);
    _heartQualityHistory[deviceId]!.add(heartQuality);
    
    // Keep only last 50 samples
    if (_heartQualityHistory[deviceId]!.length > 50) {
      _heartQualityHistory[deviceId]!.removeRange(0, _heartQualityHistory[deviceId]!.length - 50);
    }
    
    // Calculate heart rate quality percentage
    final goodHeartRates = _heartQualityHistory[deviceId]!.where((quality) => quality).length;
    final totalHeartRates = _heartQualityHistory[deviceId]!.length;
    final heartQualityPercentage = (goodHeartRates / totalHeartRates) * 100;
    
    print('Device $deviceId Heart Rate Quality: ${heartQualityPercentage.toStringAsFixed(1)}%');
  }
}
```

## Device-Specific Considerations

### MU_05 (MuseS-A08C) Devices

MU_05 devices have dedicated PPG sensors and provide direct PPG signal acquisition:

```dart
void setupMu05PpgHandling(String deviceId) {
  // MU_05 devices support direct PPG acquisition
  final channel = MusePlatformChannel();
  
  channel.ppgStreamFor(deviceId).listen((ppgPacket) {
    final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
    
    // MU_05 provides direct PPG measurements
    final irValue = channels['IR'] as double;
    final redValue = channels['RED'] as double;
    final ambientValue = channels['AMBIENT'] as double;
    
    print('MU_05 PPG - IR: $irValue, RED: $redValue, AMBIENT: $ambientValue');
  });
}
```

### MS_03 (MuseS-C378) Devices

MS_03 devices derive PPG signals from optics (fNIRS) data rather than dedicated PPG sensors:

```dart
void setupMs03PpgHandling(String deviceId) {
  final channel = MusePlatformChannel();
  
  // MS_03 devices derive PPG from optics data
  // You need to start both optics and PPG for MS_03
  channel.fnirStreamFor(deviceId).listen((opticsPacket) {
    final channels = opticsPacket['payload']['channels'] as Map<String, dynamic>;
    
    // MS_03 uses optics channels for PPG derivation
    print('MS_03 Optics data for PPG derivation:');
    channels.forEach((channelName, value) {
      print('  $channelName: $value');
    });
  });
  
  // PPG stream will contain derived data
  channel.ppgStreamFor(deviceId).listen((ppgPacket) {
    final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
    
    // This PPG data is derived from optics on MS_03
    print('MS_03 Derived PPG - IR: ${channels['IR']}, RED: ${channels['RED']}');
  });
}

Future<void> startMs03PpgAcquisition(String deviceId) async {
  // For MS_03, you typically need to start both optics and PPG
  await museController.startFnir(deviceId);  // Start optics first
  await museController.startPpg(deviceId);   // Then start PPG (derived from optics)
}
```

### Device Detection and Handling

```dart
void setupDeviceSpecificPpgHandling(String deviceId) {
  // Get device information to determine handling approach
  museController.devices$.listen((devices) {
    final device = devices.firstWhere((d) => d.id == deviceId);
    
    if (device.model != null) {
      switch (device.model) {
        case 'MU_05':
          print('Using direct PPG acquisition for MU_05');
          setupMu05PpgHandling(deviceId);
          break;
        case 'MS_03':
          print('Using optics-derived PPG for MS_03');
          setupMs03PpgHandling(deviceId);
          break;
        default:
          print('Unknown device model: ${device.model}');
      }
    }
  });
}
```

## Complete Example

Here's a complete example that demonstrates all PPG signal capabilities:

```dart
import 'package:flutter/material.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

class PpgSignalExample extends StatefulWidget {
  @override
  _PpgSignalExampleState createState() => _PpgSignalExampleState();
}

class _PpgSignalExampleState extends State<PpgSignalExample> {
  final MuseController _museController = MuseController.createDefault();
  final MusePlatformChannel _channel = MusePlatformChannel();
  final PpgQualityMonitor _qualityMonitor = PpgQualityMonitor();
  
  String? _connectedDeviceId;
  Map<String, DeviceSignalState> _deviceSignals = {};
  List<Map<String, dynamic>> _ppgDataHistory = [];
  List<Map<String, dynamic>> _ppgQualityHistory = [];
  List<Map<String, dynamic>> _heartQualityHistory = [];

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

    // Listen to raw PPG data
    if (_connectedDeviceId != null) {
      _channel.ppgStreamFor(_connectedDeviceId!).listen((ppgPacket) {
        setState(() {
          _ppgDataHistory.add(ppgPacket);
          if (_ppgDataHistory.length > 100) {
            _ppgDataHistory.removeAt(0);
          }
        });
      });

      // Listen to PPG quality data
      _channel.ppgQualityStreamFor(_connectedDeviceId!).listen((qualityPacket) {
        final channels = qualityPacket['payload']['channels'] as Map<String, dynamic>;
        final qualityMap = Map<String, bool>.from(channels);
        _qualityMonitor.updatePpgQuality(_connectedDeviceId!, qualityMap);
        
        setState(() {
          _ppgQualityHistory.add(qualityPacket);
          if (_ppgQualityHistory.length > 50) {
            _ppgQualityHistory.removeAt(0);
          }
        });
      });

      // Listen to heart quality data
      _channel.heartQualityStreamFor(_connectedDeviceId!).listen((heartPacket) {
        final channels = heartPacket['payload']['channels'] as Map<String, dynamic>;
        final heartQuality = channels['HEART'] as bool;
        _qualityMonitor.updateHeartQuality(_connectedDeviceId!, heartQuality);
        
        setState(() {
          _heartQualityHistory.add(heartPacket);
          if (_heartQualityHistory.length > 50) {
            _heartQualityHistory.removeAt(0);
          }
        });
      });
    }
  }

  Future<void> _startPpgAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    // Start PPG signal acquisition and quality monitoring
    await _museController.startPpg(_connectedDeviceId!);
    await _museController.startPpgQuality(_connectedDeviceId!);
    await _museController.startHeartQuality(_connectedDeviceId!);
  }

  Future<void> _stopPpgAcquisition() async {
    if (_connectedDeviceId == null) return;
    
    // Stop PPG signal acquisition and quality monitoring
    await _museController.stopPpg(_connectedDeviceId!);
    await _museController.stopPpgQuality(_connectedDeviceId!);
    await _museController.stopHeartQuality(_connectedDeviceId!);
  }

  @override
  Widget build(BuildContext context) {
    final signalState = _connectedDeviceId != null ? _deviceSignals[_connectedDeviceId!] : null;
    final isPpgActive = signalState?.isPpgActive ?? false;

    return Scaffold(
      appBar: AppBar(title: Text('PPG Signal Example')),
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
                    Text('PPG Signal Controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: isPpgActive ? _stopPpgAcquisition : _startPpgAcquisition,
                      child: Text(isPpgActive ? 'Stop PPG Acquisition' : 'Start PPG Acquisition'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isPpgActive ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    if (signalState != null) ...[
                      SizedBox(height: 8),
                      Text('PPG Packets: ${signalState.ppgCount}'),
                      Text('PPG Quality Packets: ${signalState.ppgQualityCount}'),
                      Text('Heart Quality Packets: ${signalState.heartQualityCount}'),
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
                  // PPG Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Raw PPG Data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _ppgDataHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _ppgDataHistory[_ppgDataHistory.length - 1 - index];
                                  final channels = packet['payload']['channels'] as Map<String, dynamic>;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Time: ${DateTime.fromMillisecondsSinceEpoch(packet['timestamp'])}'),
                                          Text('IR: ${channels['IR']?.toStringAsFixed(2) ?? 'N/A'}'),
                                          Text('RED: ${channels['RED']?.toStringAsFixed(2) ?? 'N/A'}'),
                                          Text('AMBIENT: ${channels['AMBIENT']?.toStringAsFixed(2) ?? 'N/A'}'),
                                          if (channels['IR_microamps'] != null)
                                            Text('IR (μA): ${channels['IR_microamps']?.toStringAsFixed(2)}'),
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
                  
                  // PPG Quality Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('PPG Signal Quality', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _ppgQualityHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _ppgQualityHistory[_ppgQualityHistory.length - 1 - index];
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
                  
                  // Heart Quality Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Heart Rate Quality', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _heartQualityHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _heartQualityHistory[_heartQualityHistory.length - 1 - index];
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
Future<void> startPpgSafely(String deviceId) async {
  if (!museController.canStartSignal(deviceId, 'ppg')) {
    final error = museController.getUnsupportedSignalError(deviceId, 'ppg');
    print('Cannot start PPG: $error');
    return;
  }
  
  await museController.startPpg(deviceId);
}
```

### 2. Handle Device-Specific Requirements

```dart
Future<void> startPpgWithDeviceHandling(String deviceId) async {
  // Get device model to determine approach
  final devices = await museController.devices$.first;
  final device = devices.firstWhere((d) => d.id == deviceId);
  
  if (device.model == 'MS_03') {
    // MS_03 requires optics to be started first for PPG derivation
    await museController.startFnir(deviceId);
  }
  
  // Start PPG (direct for MU_05, derived for MS_03)
  await museController.startPpg(deviceId);
}
```

### 3. Monitor Signal Quality Continuously

```dart
void setupComprehensivePpgMonitoring(String deviceId) {
  // Start all PPG-related quality monitoring
  museController.startPpgQuality(deviceId);
  museController.startHeartQuality(deviceId);
}
```

### 4. Handle Data Rate Appropriately

```dart
class PpgDataProcessor {
  final int _maxHistorySize = 1000;
  final List<Map<String, dynamic>> _dataBuffer = [];
  
  void processPpgData(Map<String, dynamic> ppgPacket) {
    _dataBuffer.add(ppgPacket);
    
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
    // Perform heart rate analysis, filtering, or storage
  }
}
```

### 5. Use Appropriate Data Types

```dart
void analyzePpgData(Map<String, dynamic> ppgPacket) {
  final channels = ppgPacket['payload']['channels'] as Map<String, dynamic>;
  
  // Convert to appropriate data types
  final irValue = (channels['IR'] as num).toDouble();
  final redValue = (channels['RED'] as num).toDouble();
  final ambientValue = (channels['AMBIENT'] as num).toDouble();
  
  // Perform heart rate analysis
  _calculateHeartRate(irValue, redValue, ambientValue);
}
```

### 6. Clean Up Resources

```dart
@override
void dispose() {
  // Stop all PPG signal acquisition
  if (_connectedDeviceId != null) {
    _stopPpgAcquisition();
  }
  
  // Dispose controllers
  _museController.dispose();
  super.dispose();
}
```

## Summary

This tutorial covered the complete PPG signal handling capabilities of the Muse SDK Dart API:

1. **Raw PPG Signal Acquisition**: Start/stop PPG data streaming and listen to real-time heart rate data
2. **PPG Signal Quality Monitoring**: Monitor individual channel quality and overall heart rate detection quality
3. **Device-Specific Handling**: Different approaches for MU_05 (direct PPG) vs MS_03 (optics-derived PPG)
4. **Advanced Processing**: Use quality monitoring and data processing for robust heart rate analysis
5. **Best Practices**: Follow recommended patterns for reliable PPG applications

### Key Differences Between Device Models

- **MU_05 (MuseS-A08C)**: Direct PPG sensor with dedicated IR, RED, and AMBIENT channels
- **MS_03 (MuseS-C378)**: PPG signals derived from optics (fNIRS) data, requiring both optics and PPG to be started

The Muse SDK provides a powerful platform for PPG signal acquisition and heart rate analysis. By following these patterns and best practices, you can build reliable applications that effectively capture and process heart rate data from Muse devices.

For information about device presets and signal configuration, see the [Presets Tutorial](presets.md).
