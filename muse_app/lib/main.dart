/// Main entry point for the Muse EEG app.
/// Uses Flutter's MaterialApp to create a basic app with a home page that displays the status of the Muse EEG SDK.
/// Implements platform channel integration for device discovery and connection management.
library;

import 'package:flutter/material.dart';
import 'services/muse_platform_channel.dart';
import 'models/muse_device.dart';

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
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';

  @override
  void initState() {
    super.initState();
    _setupEventListeners();
  }

  /// Sets up event listeners for the Muse EEG SDK.
  /// 
  /// Listens for device discovery, connection status, and error events from the MusePlatformChannel.
  /// Updates the state of the app in response to these events.
  void _setupEventListeners() {
    // Listen for device discovery
    _museChannel.deviceDiscoveryStream.listen((device) {
      setState(() {
        if (!_devices.any((d) => d.id == device.id)) {
          _devices.add(device);
        }
      });
    });

    // Listen for connection status
    _museChannel.connectionStatusStream.listen((status) {
      setState(() {
        _status = 'Connection: ${status.connectionState}';
      });
    });

    // Listen for errors
    _museChannel.errorEventsStream.listen((error) {
      setState(() {
        _status = 'Error: $error';
      });
    });

    // Listen for permission status updates through EventChannel
    // Note: Permission events come through the EventChannel, not error stream
    // We'll handle this in the native side by sending proper events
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
      return;
    }
    
    setState(() {
      _isInitialized = success;
      _status = success ? 'SDK Initialized' : 'Initialization Failed';
    });
  }

  /// Scans for Muse devices.
  /// 
  /// Checks if the SDK is initialized and calls the scanDevices method from the MusePlatformChannel.
  /// Updates the state of the app in response to the device discovery result.
  Future<void> _scanDevices() async {
    if (!_isInitialized) {
      setState(() {
        _status = 'Please initialize SDK first';
      });
      return;
    }

    setState(() {
      _status = 'Scanning...';
      _devices.clear();
    });

    final devices = await _museChannel.scanDevices();
    setState(() {
      _devices = devices;
      _status = 'Found ${devices.length} devices';
    });
  }

  /// Builds the main home page UI.
  /// 
  /// Displays the current status of the Muse EEG SDK, discovered Muse devices, and manages device connection events.
  /// Integrates with the MusePlatformChannel to listen for device discovery, connection status, and error events.
  /// Provides the primary user interface for interacting with Muse EEG devices.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: $_status', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _isInitialized ? null : _initializeSDK,
                  child: const Text('Initialize SDK'),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isInitialized ? _scanDevices : null,
                  child: const Text('Scan Devices'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Devices Found: ${_devices.length}', style: Theme.of(context).textTheme.titleMedium),
            Expanded(
              child: ListView.builder(
                itemCount: _devices.length,
                itemBuilder: (context, index) {
                  final device = _devices[index];
                  return ListTile(
                    title: Text(device.name),
                    subtitle: Text('${device.address} (RSSI: ${device.rssi})'),
                    trailing: device.isConnected 
                        ? const Icon(Icons.bluetooth_connected, color: Colors.green)
                        : const Icon(Icons.bluetooth, color: Colors.grey),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
