/// Main entry point for the Muse EEG app.
/// Uses Flutter's MaterialApp to create a basic app with a home page that displays the status of the Muse EEG SDK.
/// Implements platform channel integration for device discovery and connection management.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Add this import
import 'services/muse_platform_channel.dart';
import 'models/muse_device.dart';

const EventChannel _eventChannel = EventChannel('muse_events');

void main() {
  runApp(const MyApp());
}

/// The root widget for the Muse EEG app.
/// 
/// Sets up the MaterialApp with theming and the main home page.
/// This widget is stateless and serves as the entry point for the app's UI.
/// It configures the app title, color scheme, and initial route.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Muse EEG App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Muse EEG App'),
    );
  }
}

/// The main home page widget for the Muse EEG app.
/// 
/// Displays the current status of the Muse EEG SDK, discovered Muse devices, and manages device connection events.
/// Integrates with the MusePlatformChannel to listen for device discovery, connection status, and error events.
/// Provides the primary user interface for interacting with Muse EEG devices.
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

/// State class for [MyHomePage].
/// 
/// Manages the state and logic for the main home page of the Muse EEG app, including:
/// - Initializing the Muse SDK
/// - Discovering and listing Muse devices
/// - Handling device connection status and error events via platform channels
/// - Updating the UI in response to device and status changes
/// 
/// Integrates with [MusePlatformChannel] to listen for device discovery, connection, and error streams.
/// Maintains the list of discovered devices, initialization state, and current status message.
/// 
class _MyHomePageState extends State<MyHomePage> {
  final MusePlatformChannel _museChannel = MusePlatformChannel();
  bool _isInitialized = false;
  bool _isScanning = false;
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';
  String _scanStatus = 'Ready to scan';

  @override
  void initState() {
    super.initState();
    _setupEventListeners();
  }

  void _setupEventListeners() {
    // Listen for error events with proper stream error handling
    _museChannel.errorEventsStream.listen(
      (eventString) {
        setState(() {
          _status = 'Error: $eventString';
        });
      },
      onError: (error) {
        setState(() {
          _status = 'Stream error: $error';
        });
      },
    );

    // Listen to raw event stream and filter by type
    _eventChannel.receiveBroadcastStream().listen((event) {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        
        switch (eventType) {
          case 'deviceDiscovery':
            final data = event['data'] as Map<String, dynamic>;
            final devices = data['devices'] as List<dynamic>? ?? [];
            final scanActive = data['scanActive'] as bool? ?? false;
            
            setState(() {
              _devices = devices.map((device) => MuseDevice.fromMap(device)).toList();
              _isScanning = scanActive;
              _scanStatus = 'Found ${_devices.length} devices';
            });
            break;
            
          case 'scanStatus':
            final data = event['data'] as Map<String, dynamic>;
            final status = data['status'] as String;
            final message = data['message'] as String;
            
            setState(() {
              _isScanning = status == 'started';
              _scanStatus = message;
            });
            break;
            
          case 'connectionStatus':
            final data = event['data'] as Map<String, dynamic>;
            final deviceId = data['id'] as String;
            final connectionState = data['connectionState'] as String;
            
            setState(() {
              final deviceIndex = _devices.indexWhere((d) => d.id == deviceId);
              if (deviceIndex != -1) {
                _devices[deviceIndex] = _devices[deviceIndex].copyWith(
                  connectionState: connectionState,
                  isConnected: connectionState == 'CONNECTED',
                );
              }
            });
            break;
            
          case 'connectionError':
          case 'scanError':
          case 'discoveryError':
            final data = event['data'] as Map<String, dynamic>;
            final error = data['error'] as String? ?? 'Unknown error';
            setState(() {
              _status = 'Error: $error';
            });
            break;
        }
      }
    });
  }

  /// Initializes the Muse EEG SDK.
  /// 
  /// Sets the status to initializing and calls the initializeSDK method from the MusePlatformChannel.
  /// Updates the state of the app in response to the initialization result.
  Future<void> _initializeSDK() async {
    setState(() {
      _status = 'Initializing...';
    });

    final bool success = await _museChannel.initializeSDK();
    
    if (!success) {
      setState(() {
        _status = 'Waiting for permissions...';
      });
      // The native side will request permissions and re-initialize automatically
      // We'll wait for the user to grant permissions
      return;
    }
    
    setState(() {
      _isInitialized = success;
      _status = success ? 'SDK Initialized' : 'Initialization Failed';
    });
  }

  /// Starts or stops device scanning based on current state
  Future<void> _toggleScan() async {
    if (!_isInitialized) {
      setState(() {
        _status = 'Please initialize SDK first';
      });
      return;
    }

    try {
      if (_isScanning) {
        await _museChannel.stopDeviceScan();
      } else {
        await _museChannel.startDeviceScan();
      }
    } catch (e) {
      setState(() {
        _status = 'Scan error: $e';
      });
    }
  }

  /// Builds the scan control section
  Widget _buildScanControls() {
    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Device Discovery',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isInitialized ? _toggleScan : null,
                    icon: Icon(_isScanning ? Icons.stop : Icons.search),
                    label: Text(_isScanning ? 'Stop Scan' : 'Start Scan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isScanning ? Colors.red : Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _scanStatus,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the device list section
  Widget _buildDeviceList() {
    if (_devices.isEmpty) {
      return Card(
        margin: const EdgeInsets.all(16.0),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              Icon(
                Icons.bluetooth_searching,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                'No devices found',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              Text(
                'Start scanning to discover Muse devices',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Discovered Devices (${_devices.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _devices.length,
            itemBuilder: (context, index) {
              final device = _devices[index];
              return ListTile(
                leading: Icon(
                  _getDeviceIcon(device.connectionState),
                  color: _getDeviceColor(device.connectionState),
                ),
                title: Text(device.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${device.model} • ${device.address}'),
                    Text('Status: ${device.connectionState}'),
                  ],
                ),
                trailing: ElevatedButton(
                  onPressed: device.connectionState == 'CONNECTED' 
                    ? () => _disconnectDevice(device)
                    : () => _connectDevice(device),
                  child: Text(
                    device.connectionState == 'CONNECTED' ? 'Disconnect' : 'Connect'
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Gets the appropriate icon for device connection state
  IconData _getDeviceIcon(String connectionState) {
    switch (connectionState) {
      case 'CONNECTED':
        return Icons.bluetooth_connected;
      case 'CONNECTING':
        return Icons.bluetooth_searching;
      case 'DISCONNECTING':
        return Icons.bluetooth_disabled;
      default:
        return Icons.bluetooth;
    }
  }

  /// Gets the appropriate color for device connection state
  Color _getDeviceColor(String connectionState) {
    switch (connectionState) {
      case 'CONNECTED':
        return Colors.green;
      case 'CONNECTING':
        return Colors.orange;
      case 'DISCONNECTING':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  /// Connects to a specific device
  Future<void> _connectDevice(MuseDevice device) async {
    try {
      await _museChannel.connectDevice(device.id);
      setState(() {
        _status = 'Connecting to ${device.name}...';
      });
    } catch (e) {
      setState(() {
        _status = 'Connection failed: $e';
      });
    }
  }

  /// Disconnects from a specific device
  Future<void> _disconnectDevice(MuseDevice device) async {
    try {
      await _museChannel.disconnectDevice(device.id);
      setState(() {
        _status = 'Disconnecting from ${device.name}...';
      });
    } catch (e) {
      setState(() {
        _status = 'Disconnection failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Muse EEG App'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildSDKControls(),
            _buildScanControls(),
            _buildDeviceList(),
          ],
        ),
      ),
    );
  }

  /// Builds the SDK initialization controls
  Widget _buildSDKControls() {
    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'SDK Initialization',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isInitialized ? null : _initializeSDK,
              child: Text(_isInitialized ? 'SDK Initialized' : 'Initialize SDK'),
            ),
            const SizedBox(height: 8),
            Text(
              _status,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
