# Listening to Battery and Artifact Signals from Muse Devices

This tutorial provides a comprehensive guide to listening to Battery and Artifact signals from Muse devices using the Dart API layer. You'll learn how to monitor device battery levels and detect motion artifacts, blinks, and jaw clenching that can affect signal quality.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Battery Signal Monitoring](#battery-signal-monitoring)
4. [Artifact Signal Detection](#artifact-signal-detection)
5. [Complete Example](#complete-example)
6. [Best Practices](#best-practices)

## Overview

The Muse SDK provides access to two important auxiliary signal types:

- **Battery Signals**: Real-time monitoring of device battery level
- **Artifact Signals**: Detection of motion artifacts, blinks, and jaw clenching that can interfere with EEG signal quality

### Signal Types Available

| Signal Type | Description | Sampling Rate | Data Type |
|-------------|-------------|---------------|-----------|
| **BATTERY** | Device battery level | ~1 Hz | Percentage (0-100) |
| **ARTIFACTS** | Motion/blink/jaw clench detection | ~1 Hz | Boolean flags |

## Prerequisites

Before working with Battery and Artifact signals, ensure you have:

1. **Connected Device**: A Muse device connected and ready
2. **Initialized Controller**: MuseController initialized and ready

```dart
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

// Initialize the controller
final museController = MuseController.createDefault();
```

## Battery Signal Monitoring

### Overview

Battery signals provide real-time monitoring of the device's battery level. Unlike other signals, battery monitoring doesn't require explicit start/stop commands - it's automatically available when the device is connected.

### Listening to Battery Data

#### Using MusePlatformChannel (For Raw Data Access)

```dart
void setupBatteryListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to battery data packets
  channel.batteryStreamFor(deviceId).listen((Map<String, dynamic> batteryPacket) {
    final timestamp = batteryPacket['timestamp'] as int;
    final payload = batteryPacket['payload'] as Map<String, dynamic>;
    final batteryLevel = payload['battery_level'] as double;
    
    print('Battery Level at ${DateTime.fromMillisecondsSinceEpoch(timestamp)}: ${batteryLevel.toStringAsFixed(1)}%');
  });
}
```

### Battery Data Structure

Battery data packets have the following structure:

```dart
{
  'deviceId': 'MUSE-12345',
  'type': 'BATTERY',
  'payload': {
    'timestamp': 1234567890123,
    'battery_level': 85.5  // Battery percentage (0-100)
  },
  'timestamp': 1234567890123
}
```

### Battery Level Monitoring Class

```dart
class BatteryMonitor {
  final Map<String, List<double>> _batteryHistory = {};
  final Map<String, double> _lastBatteryLevel = {};
  
  void updateBatteryLevel(String deviceId, double batteryLevel) {
    _batteryHistory.putIfAbsent(deviceId, () => []);
    _batteryHistory[deviceId]!.add(batteryLevel);
    _lastBatteryLevel[deviceId] = batteryLevel;
    
    // Keep only last 100 samples
    if (_batteryHistory[deviceId]!.length > 100) {
      _batteryHistory[deviceId]!.removeRange(0, _batteryHistory[deviceId]!.length - 100);
    }
    
    // Check for low battery warning
    if (batteryLevel < 20.0) {
      print('⚠️ Low battery warning for device $deviceId: ${batteryLevel.toStringAsFixed(1)}%');
    } else if (batteryLevel < 10.0) {
      print('🔴 Critical battery level for device $deviceId: ${batteryLevel.toStringAsFixed(1)}%');
    }
  }
  
  double? getLastBatteryLevel(String deviceId) {
    return _lastBatteryLevel[deviceId];
  }
  
  double? getAverageBatteryLevel(String deviceId) {
    final history = _batteryHistory[deviceId];
    if (history == null || history.isEmpty) return null;
    
    return history.reduce((a, b) => a + b) / history.length;
  }
}
```

## Artifact Signal Detection

### Overview

Artifact signals detect various types of interference that can affect EEG signal quality:

- **Headband Fit**: Whether the headband is properly positioned
- **Blink Detection**: Eye blinks that create artifacts in frontal EEG channels
- **Jaw Clench**: Jaw muscle activity that can interfere with temporal EEG channels

### Starting Artifact Detection

```dart
Future<void> startArtifactDetection(String deviceId) async {
  try {
    // Check if artifacts detection is supported
    if (!museController.canStartSignal(deviceId, 'artifacts')) {
      final error = museController.getUnsupportedSignalError(deviceId, 'artifacts');
      print('Cannot start artifacts detection: $error');
      return;
    }
    
    // Start artifacts detection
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
```

### Listening to Artifact Data

#### Using MuseController (Recommended for UI)

```dart
void setupArtifactDataListener() {
  // Listen to device signal states to track artifacts activity
  museController.signals$.listen((Map<String, DeviceSignalState> signals) {
    signals.forEach((deviceId, signalState) {
      if (signalState.isArtifactsActive) {
        print('Device $deviceId Artifacts: ${signalState.artifactsCount} packets received');
      }
    });
  });
}
```

#### Using MusePlatformChannel (For Raw Data Access)

```dart
void setupRawArtifactListener(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Listen to artifacts detection data packets
  channel.artifactsStreamFor(deviceId).listen((Map<String, dynamic> artifactsPacket) {
    final timestamp = artifactsPacket['timestamp'] as int;
    final payload = artifactsPacket['payload'] as Map<String, dynamic>;
    
    final headbandOn = payload['headbandOn'] as bool;
    final blink = payload['blink'] as bool;
    final jawClench = payload['jawClench'] as bool;
    
    print('Artifacts at ${DateTime.fromMillisecondsSinceEpoch(timestamp)}:');
    print('  Headband on: $headbandOn');
    print('  Blink detected: $blink');
    print('  Jaw clench detected: $jawClench');
  });
}
```

### Artifact Data Structure

Artifact data packets have the following structure:

```dart
{
  'deviceId': 'MUSE-12345',
  'type': 'ARTIFACTS',
  'payload': {
    'timestamp': 1234567890123,
    'headbandOn': true,    // Whether headband is properly positioned
    'blink': false,        // Whether a blink was detected
    'jawClench': false     // Whether jaw clenching was detected
  },
  'timestamp': 1234567890123
}
```

### Stopping Artifact Detection

```dart
Future<void> stopArtifactDetection(String deviceId) async {
  try {
    await museController.stopArtifacts(deviceId);
    print('Artifacts detection stopped for device: $deviceId');
  } catch (e) {
    print('Error stopping artifacts detection: $e');
  }
}
```

### Artifact Analysis Class

```dart
class ArtifactAnalyzer {
  final Map<String, List<Map<String, bool>>> _artifactHistory = {};
  final Map<String, int> _blinkCount = {};
  final Map<String, int> _jawClenchCount = {};
  
  void updateArtifacts(String deviceId, Map<String, bool> artifacts) {
    _artifactHistory.putIfAbsent(deviceId, () => []);
    _artifactHistory[deviceId]!.add(artifacts);
    
    // Keep only last 100 samples
    if (_artifactHistory[deviceId]!.length > 100) {
      _artifactHistory[deviceId]!.removeAt(0);
    }
    
    // Count artifacts
    if (artifacts['blink'] == true) {
      _blinkCount[deviceId] = (_blinkCount[deviceId] ?? 0) + 1;
    }
    
    if (artifacts['jawClench'] == true) {
      _jawClenchCount[deviceId] = (_jawClenchCount[deviceId] ?? 0) + 1;
    }
    
    // Analyze signal quality
    _analyzeSignalQuality(deviceId, artifacts);
  }
  
  void _analyzeSignalQuality(String deviceId, Map<String, bool> artifacts) {
    if (artifacts['headbandOn'] == false) {
      print('⚠️ Poor headband fit detected for device $deviceId');
    }
    
    if (artifacts['blink'] == true) {
      print('👁️ Blink detected for device $deviceId - may affect frontal EEG channels');
    }
    
    if (artifacts['jawClench'] == true) {
      print('🦷 Jaw clench detected for device $deviceId - may affect temporal EEG channels');
    }
  }
  
  double getArtifactRate(String deviceId, String artifactType) {
    final history = _artifactHistory[deviceId];
    if (history == null || history.isEmpty) return 0.0;
    
    final artifactCount = history.where((sample) => sample[artifactType] == true).length;
    return artifactCount / history.length;
  }
  
  int getTotalBlinks(String deviceId) {
    return _blinkCount[deviceId] ?? 0;
  }
  
  int getTotalJawClenches(String deviceId) {
    return _jawClenchCount[deviceId] ?? 0;
  }
}
```

## Complete Example

Here's a complete example that demonstrates both Battery and Artifact signal capabilities:

```dart
import 'package:flutter/material.dart';
import 'package:muse_app/controllers/muse_controller.dart';
import 'package:muse_app/services/muse_platform_channel.dart';
import 'package:muse_app/models/muse_data.dart';
import 'package:muse_app/models/device_signal_state.dart';

class OtherSignalsExample extends StatefulWidget {
  @override
  _OtherSignalsExampleState createState() => _OtherSignalsExampleState();
}

class _OtherSignalsExampleState extends State<OtherSignalsExample> {
  final MuseController _museController = MuseController.createDefault();
  final MusePlatformChannel _channel = MusePlatformChannel();
  final BatteryMonitor _batteryMonitor = BatteryMonitor();
  final ArtifactAnalyzer _artifactAnalyzer = ArtifactAnalyzer();
  
  String? _connectedDeviceId;
  Map<String, DeviceSignalState> _deviceSignals = {};
  List<Map<String, dynamic>> _batteryHistory = [];
  List<Map<String, dynamic>> _artifactHistory = [];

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

    // Listen to battery data
    if (_connectedDeviceId != null) {
      _channel.batteryStreamFor(_connectedDeviceId!).listen((batteryPacket) {
        final batteryLevel = batteryPacket['payload']['battery_level'] as double;
        _batteryMonitor.updateBatteryLevel(_connectedDeviceId!, batteryLevel);
        
        setState(() {
          _batteryHistory.add(batteryPacket);
          if (_batteryHistory.length > 50) {
            _batteryHistory.removeAt(0);
          }
        });
      });

      // Listen to artifacts data
      _channel.artifactsStreamFor(_connectedDeviceId!).listen((artifactsPacket) {
        final payload = artifactsPacket['payload'] as Map<String, dynamic>;
        final artifacts = {
          'headbandOn': payload['headbandOn'] as bool,
          'blink': payload['blink'] as bool,
          'jawClench': payload['jawClench'] as bool,
        };
        _artifactAnalyzer.updateArtifacts(_connectedDeviceId!, artifacts);
        
        setState(() {
          _artifactHistory.add(artifactsPacket);
          if (_artifactHistory.length > 50) {
            _artifactHistory.removeAt(0);
          }
        });
      });
    }
  }

  Future<void> _startArtifactDetection() async {
    if (_connectedDeviceId == null) return;
    await _museController.startArtifacts(_connectedDeviceId!);
  }

  Future<void> _stopArtifactDetection() async {
    if (_connectedDeviceId == null) return;
    await _museController.stopArtifacts(_connectedDeviceId!);
  }

  @override
  Widget build(BuildContext context) {
    final signalState = _connectedDeviceId != null ? _deviceSignals[_connectedDeviceId!] : null;
    final isArtifactsActive = signalState?.isArtifactsActive ?? false;
    final lastBatteryLevel = _connectedDeviceId != null ? _batteryMonitor.getLastBatteryLevel(_connectedDeviceId!) : null;

    return Scaffold(
      appBar: AppBar(title: Text('Battery & Artifacts Example')),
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
                    Text('Signal Controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 16),
                    
                    // Battery Status
                    Row(
                      children: [
                        Icon(Icons.battery_std, color: _getBatteryColor(lastBatteryLevel)),
                        SizedBox(width: 8),
                        Text('Battery: ${lastBatteryLevel?.toStringAsFixed(1) ?? 'Unknown'}%'),
                      ],
                    ),
                    
                    SizedBox(height: 16),
                    
                    // Artifacts Control
                    ElevatedButton(
                      onPressed: isArtifactsActive ? _stopArtifactDetection : _startArtifactDetection,
                      child: Text(isArtifactsActive ? 'Stop Artifacts Detection' : 'Start Artifacts Detection'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isArtifactsActive ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    
                    if (signalState != null) ...[
                      SizedBox(height: 8),
                      Text('Artifacts Packets: ${signalState.artifactsCount}'),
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
                  // Battery Data
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Battery Level', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _batteryHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _batteryHistory[_batteryHistory.length - 1 - index];
                                  final batteryLevel = packet['payload']['battery_level'] as double;
                                  final timestamp = packet['timestamp'] as int;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Row(
                                        children: [
                                          Icon(Icons.battery_std, color: _getBatteryColor(batteryLevel)),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('${batteryLevel.toStringAsFixed(1)}%'),
                                                Text('${DateTime.fromMillisecondsSinceEpoch(timestamp)}', 
                                                     style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              ],
                                            ),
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
                                itemCount: _artifactHistory.length,
                                itemBuilder: (context, index) {
                                  final packet = _artifactHistory[_artifactHistory.length - 1 - index];
                                  final payload = packet['payload'] as Map<String, dynamic>;
                                  final timestamp = packet['timestamp'] as int;
                                  
                                  return Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${DateTime.fromMillisecondsSinceEpoch(timestamp)}', 
                                               style: TextStyle(fontSize: 12, color: Colors.grey)),
                                          SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Icon(Icons.headset, 
                                                   color: payload['headbandOn'] ? Colors.green : Colors.red),
                                              SizedBox(width: 4),
                                              Text('Headband: ${payload['headbandOn'] ? 'ON' : 'OFF'}'),
                                            ],
                                          ),
                                          Row(
                                            children: [
                                              Icon(Icons.visibility, 
                                                   color: payload['blink'] ? Colors.orange : Colors.grey),
                                              SizedBox(width: 4),
                                              Text('Blink: ${payload['blink'] ? 'YES' : 'NO'}'),
                                            ],
                                          ),
                                          Row(
                                            children: [
                                              Icon(Icons.restaurant, 
                                                   color: payload['jawClench'] ? Colors.red : Colors.grey),
                                              SizedBox(width: 4),
                                              Text('Jaw Clench: ${payload['jawClench'] ? 'YES' : 'NO'}'),
                                            ],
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

  Color _getBatteryColor(double? batteryLevel) {
    if (batteryLevel == null) return Colors.grey;
    if (batteryLevel > 50) return Colors.green;
    if (batteryLevel > 20) return Colors.orange;
    return Colors.red;
  }

  @override
  void dispose() {
    _museController.dispose();
    super.dispose();
  }
}
```

## Best Practices

### 1. Monitor Battery Levels Continuously

```dart
void setupBatteryMonitoring(String deviceId) {
  final channel = MusePlatformChannel();
  
  // Battery monitoring is automatic - no start/stop required
  channel.batteryStreamFor(deviceId).listen((batteryPacket) {
    final batteryLevel = batteryPacket['payload']['battery_level'] as double;
    
    // Implement battery level warnings
    if (batteryLevel < 20.0) {
      _showBatteryWarning(batteryLevel);
    }
  });
}
```

### 2. Use Artifacts for Signal Quality Assessment

```dart
void setupSignalQualityMonitoring(String deviceId) {
  // Start artifacts detection alongside other signals
  museController.startArtifacts(deviceId);
  
  final channel = MusePlatformChannel();
  channel.artifactsStreamFor(deviceId).listen((artifactsPacket) {
    final payload = artifactsPacket['payload'] as Map<String, dynamic>;
    
    // Use artifacts to assess overall signal quality
    if (payload['headbandOn'] == false) {
      _handlePoorHeadbandFit();
    }
    
    if (payload['blink'] == true || payload['jawClench'] == true) {
      _handleMotionArtifacts();
    }
  });
}
```

### 3. Implement Battery-Aware Session Management

```dart
class BatteryAwareSession {
  final String deviceId;
  final MuseController controller;
  double? _lastBatteryLevel;
  
  BatteryAwareSession(this.deviceId, this.controller) {
    _setupBatteryMonitoring();
  }
  
  void _setupBatteryMonitoring() {
    final channel = MusePlatformChannel();
    channel.batteryStreamFor(deviceId).listen((batteryPacket) {
      final batteryLevel = batteryPacket['payload']['battery_level'] as double;
      _lastBatteryLevel = batteryLevel;
      
      // Auto-stop session if battery is critically low
      if (batteryLevel < 5.0) {
        _emergencyStopSession();
      }
    });
  }
  
  void _emergencyStopSession() {
    print('🔴 Emergency stop: Battery critically low');
    // Stop all signal acquisition
    controller.stopEeg(deviceId);
    controller.stopPpg(deviceId);
    controller.stopArtifacts(deviceId);
  }
}
```

### 4. Handle Artifacts in Real-Time Processing

```dart
class ArtifactAwareProcessor {
  bool _isArtifactPresent = false;
  
  void processEegData(Map<String, dynamic> eegPacket) {
    if (_isArtifactPresent) {
      // Skip processing or mark as artifact-contaminated
      print('Skipping EEG processing due to artifacts');
      return;
    }
    
    // Normal EEG processing
    _processCleanEegData(eegPacket);
  }
  
  void updateArtifacts(Map<String, bool> artifacts) {
    _isArtifactPresent = artifacts['blink'] == true || 
                        artifacts['jawClench'] == true || 
                        artifacts['headbandOn'] == false;
  }
}
```

### 5. Clean Up Resources

```dart
@override
void dispose() {
  // Stop artifacts detection
  if (_connectedDeviceId != null) {
    _museController.stopArtifacts(_connectedDeviceId!);
  }
  
  // Dispose controllers
  _museController.dispose();
  super.dispose();
}
```

## Summary

This tutorial covered the Battery and Artifact signal handling capabilities of the Muse SDK Dart API:

1. **Battery Signal Monitoring**: Automatic monitoring of device battery levels with real-time updates
2. **Artifact Signal Detection**: Detection of headband fit, blinks, and jaw clenching that can affect EEG quality
3. **Signal Quality Assessment**: Using artifacts to assess and improve overall signal quality
4. **Battery-Aware Applications**: Implementing battery monitoring for session management
5. **Best Practices**: Following recommended patterns for robust signal monitoring

### Key Points

- **Battery signals** are automatically available and don't require start/stop commands
- **Artifact signals** require explicit start/stop and provide valuable signal quality information
- Both signal types are essential for building robust, user-friendly Muse applications
- Artifacts can be used to automatically adjust signal processing or warn users about poor signal quality

The Muse SDK provides comprehensive auxiliary signal monitoring capabilities. By following these patterns and best practices, you can build applications that effectively monitor device status and signal quality, leading to better user experiences and more reliable data collection.

For information about other signal types, see the [EEG Signals Tutorial](use_eeg_signals.md) and [PPG Signals Tutorial](use_ppg_signals.md).
