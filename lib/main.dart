/// This module defines the [MyApp] class, which is the main entry point for the Muse EEG app.
/// It uses Flutter's MaterialApp to create a basic app with a home page that displays the status of the Muse EEG SDK.
/// ### MyApp Subcomponents
///
/// - **Factory Constructor [`MyApp`]**
///   - Creates a [MyApp] instance with a title and theme.
///   - Sets up the MaterialApp with a title, theme, and home page.

/// - **Factory Constructor [`MyHomePage`]**
///   - Creates a [MyHomePage] instance with a title.
///   - Sets up the StatefulWidget for the home page.

/// - **StatefulWidget [`MyHomePage`]**
///   - Creates a [MyHomePage] instance with a title.
///   - Sets up the StatefulWidget for the home page.

import 'package:flutter/material.dart';
import 'services/muse_platform_channel.dart';

void main() {
  runApp(const MyApp());
}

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

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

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
  }

  Future<void> _initializeSDK() async {
    setState(() {
      _status = 'Initializing...';
    });

    final bool success = await _museChannel.initializeSDK();
    setState(() {
      _isInitialized = success;
      _status = success ? 'SDK Initialized' : 'Initialization Failed';
    });
  }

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