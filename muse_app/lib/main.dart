/// Main entry point for the Muse EEG app.
///
/// This module provides the Flutter application entry point and UI components for interacting
/// with Muse EEG devices. It implements a clean separation of concerns where the UI layer
/// delegates all business logic to the MuseController, maintaining a pure presentation layer.
///
/// The app uses Flutter's MaterialApp to create a modern UI with device discovery, connection
/// management, and real-time signal monitoring capabilities.
///
import 'package:flutter/material.dart';
import 'dart:async';
import 'controllers/muse_controller.dart';
import 'models/muse_device.dart';
import 'models/device_signal_state.dart';
import 'models/preset_option.dart';
import 'services/muse_platform_channel.dart';

// Removed: direct EventChannel usage here; handled inside MusePlatformChannel

/// Application entry point.
///
/// Initializes and runs the Flutter application with the MyApp widget as the root.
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

  /// Builds the MaterialApp widget with theme configuration.
  ///
  /// [context] The build context for the widget.
  ///
  /// Returns a MaterialApp widget configured with the app theme and home page.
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
  late final MuseController _controller;
  bool _isInitialized = false;
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';
  String _scanStatus = 'Ready to scan';
  String? _lastError;
  DateTime? _lastErrorTime;

  // Per-device signal state
  final Map<String, DeviceSignalState> _deviceSignals = {};

  // Device expansion state for showing comprehensive details
  final Map<String, bool> _expandedDevices = {};

  /// Fetch preset information for a device.
  ///
  /// Retrieves available presets and current preset configuration for the specified device.
  /// This information is used to determine which signals are supported by the device.
  ///
  /// [deviceId] The unique identifier of the device to fetch preset info for.
  Future<void> _fetchPresetInfo(String deviceId) async {
    await _controller.fetchPresetInfo(deviceId);
  }

  /// Set preset for a device.
  ///
  /// Applies the specified preset to the device, which determines which signals
  /// are available for acquisition. Shows an error message if the operation fails.
  ///
  /// [deviceId] The unique identifier of the device.
  /// [presetName] The name of the preset to apply.
  Future<void> _setPreset(String deviceId, String presetName) async {
    final success = await _controller.setPreset(deviceId, presetName);

    if (!success && mounted) {
      // Show error message only on failure
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to set preset: $presetName'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Toggle the expansion state of a device to show/hide comprehensive details.
  ///
  /// When expanding a device, automatically fetches preset information to display
  /// available signal configurations and current preset settings.
  ///
  /// [deviceId] The unique identifier of the device to toggle expansion for.
  void _toggleDeviceExpansion(String deviceId) {
    setState(() {
      _expandedDevices[deviceId] = !(_expandedDevices[deviceId] ?? false);
    });

    // Fetch preset info when expanding device details
    if (_expandedDevices[deviceId] ?? false) {
      _fetchPresetInfo(deviceId);
    }
  }

  /// Build the comprehensive device details widget
  Widget _buildDeviceDetails(MuseDevice device) {
    // For now, show basic device info without fetching detailed info
    // This could be enhanced later by adding device info to the controller
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoSection('Device Information', [
            _buildInfoRow('Device ID', device.id),
            _buildInfoRow('Name', device.name),
            _buildInfoRow('Address', device.address),
            _buildInfoRow('Model', device.model ?? 'Unknown'),
            _buildInfoRow('Firmware', device.firmwareVersion ?? 'Unknown'),
            _buildInfoRow(
              'Battery',
              device.batteryLevel != null
                  ? '${device.batteryLevel}%'
                  : 'Unknown',
            ),
          ]),
          _buildPresetSection(device.id),
        ],
      ),
    );
  }

  /// Build an information section with title and content
  Widget _buildInfoSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        ...children,
        const Divider(),
      ],
    );
  }

  /// Build an information row with label and value
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }

  /// Build a preset selection section
  Widget _buildPresetSection(String deviceId) {
    final state = _deviceSignals[deviceId];
    if (state == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
          child: Text(
            'Preset Configuration',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.availablePresets.isNotEmpty) ...[
                DropdownButtonFormField<PresetOption>(
                  initialValue: state.availablePresets.firstWhere(
                    (preset) => preset.name == state.currentPreset,
                    orElse: () => state.availablePresets.first,
                  ),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  menuMaxHeight: 440,
                  isExpanded: true,
                  selectedItemBuilder: (context) {
                    return state.availablePresets.map((preset) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          preset.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList();
                  },
                  items: state.availablePresets.map((preset) {
                    return DropdownMenuItem<PresetOption>(
                      value: preset,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              preset.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              preset.description,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[600],
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: state.isApplyingPreset
                      ? null
                      : (PresetOption? newPreset) {
                          if (newPreset != null &&
                              newPreset.name != state.currentPreset) {
                            _setPreset(deviceId, newPreset.name);
                          }
                        },
                ),
                const SizedBox(height: 8),
                // Signal support badges
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    if (state.currentPreset != null) ...[
                      _buildSignalBadge('EEG', state.isSignalSupported('eeg')),
                      _buildSignalBadge('PPG', state.isSignalSupported('ppg')),
                      _buildSignalBadge(
                        'OPT',
                        state.isSignalSupported('optics'),
                      ),
                      _buildSignalBadge(
                        'THERM',
                        state.isSignalSupported('thermistor'),
                      ),
                      _buildSignalBadge(
                        'HSI',
                        state.isSignalSupported('hsi_precision'),
                      ),
                      _buildSignalBadge(
                        'BANDS',
                        state.isSignalSupported('band_powers'),
                      ),
                      _buildSignalBadge(
                        'EEG-D',
                        state.isSignalSupported('eeg_derived'),
                      ),
                    ],
                  ],
                ),
              ] else ...[
                Text(
                  'Loading presets...',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              if (state.isApplyingPreset) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Applying preset...',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }

  /// Build a signal support badge
  Widget _buildSignalBadge(String label, bool isSupported) {
    return Chip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: isSupported ? Colors.white : Colors.grey[400],
          fontWeight: FontWeight.w500,
        ),
      ),
      backgroundColor: isSupported ? Colors.green : Colors.grey[300],
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  /// Show a tooltip message for disabled signal buttons
  void _showDisabledSignalTooltip(
    BuildContext context,
    String signalType,
    String? currentPreset,
  ) {
    final presetName = currentPreset ?? "None";
    final message = '$signalType not supported by current preset: $presetName';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.orange[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// Show error message when trying to start an unsupported signal
  void _showUnsupportedSignalError(
    BuildContext context,
    String signalType,
    String? currentPreset,
  ) {
    final presetName = currentPreset ?? "None";
    final message =
        'Cannot start $signalType: not supported by current preset ($presetName)';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.red[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = MuseController.createDefault();
    _setupControllerSubscriptions();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setupControllerSubscriptions() {
    // Subscribe to controller streams for UI updates
    _controller.devices$.listen((devices) {
      if (mounted) {
        setState(() {
          _devices = devices;
        });
      }
    });

    _controller.status$.listen((status) {
      if (mounted) {
        setState(() {
          _status = status;
        });
      }
    });

    _controller.errorMessage$.listen((errorMessage) {
      if (mounted) {
        setState(() {
          _lastError = errorMessage;
          _lastErrorTime = errorMessage != null ? DateTime.now() : null;
        });
      }
    });

    _controller.signals$.listen((signals) {
      if (mounted) {
        print(
          '🔍 UI DEBUG: Received signals update: ${signals.length} devices',
        );
        for (final entry in signals.entries) {
          final state = entry.value;
          print(
            '🔍 UI DEBUG: Device ${entry.key}: currentPreset=${state.currentPreset}, supportsPpg=${state.supportsPpg}, isSignalSupported(ppg)=${state.isSignalSupported('ppg')}',
          );
        }
        setState(() {
          _deviceSignals.clear();
          _deviceSignals.addAll(signals);
        });
      }
    });

    _controller.scanStatus$.listen((scanStatus) {
      if (mounted) {
        setState(() {
          _scanStatus = scanStatus;
        });
      }
    });
  }

  /// Toggle scan state
  Future<void> _toggleScan() async {
    if (_controller.isScanning) {
      await _controller.stopScan();
    } else {
      await _controller.startScan();
    }
  }

  /// Connect to a device
  Future<void> _connectDevice(MuseDevice device) async {
    await _controller.connect(device.id);
  }

  /// Disconnect from a device
  Future<void> _disconnectDevice(MuseDevice device) async {
    await _controller.disconnect(device.id);
  }

  // --- Signal Control Methods ---

  Future<void> _startEegFor(String deviceId) async {
    final success = await _controller.startEeg(deviceId);
    if (!success && mounted) {
      _showUnsupportedSignalError(
        context,
        'EEG',
        _deviceSignals[deviceId]?.currentPreset,
      );
    }
  }

  Future<void> _stopEegFor(String deviceId) async {
    await _controller.stopEeg(deviceId);
  }

  Future<void> _startPpgFor(String deviceId) async {
    final success = await _controller.startPpg(deviceId);
    if (!success && mounted) {
      _showUnsupportedSignalError(
        context,
        'PPG',
        _deviceSignals[deviceId]?.currentPreset,
      );
    }
  }

  Future<void> _stopPpgFor(String deviceId) async {
    await _controller.stopPpg(deviceId);
  }

  Future<void> _startFnirFor(String deviceId) async {
    final success = await _controller.startFnir(deviceId);
    if (!success && mounted) {
      _showUnsupportedSignalError(
        context,
        'FNIR (Optics)',
        _deviceSignals[deviceId]?.currentPreset,
      );
    }
  }

  Future<void> _stopFnirFor(String deviceId) async {
    await _controller.stopFnir(deviceId);
  }

  // --- Quality measurement controls ---
  Future<void> _startEegQualityFor(String deviceId) async {
    await _controller.startEegQuality(deviceId);
  }

  Future<void> _stopEegQualityFor(String deviceId) async {
    await _controller.stopEegQuality(deviceId);
  }

  Future<void> _startPpgQualityFor(String deviceId) async {
    await _controller.startPpgQuality(deviceId);
  }

  Future<void> _stopPpgQualityFor(String deviceId) async {
    await _controller.stopPpgQuality(deviceId);
  }

  Future<void> _startFnirQualityFor(String deviceId) async {
    await _controller.startFnirQuality(deviceId);
  }

  Future<void> _stopFnirQualityFor(String deviceId) async {
    await _controller.stopFnirQuality(deviceId);
  }

  Future<void> _startArtifactsFor(String deviceId) async {
    await _controller.startArtifacts(deviceId);
  }

  Future<void> _stopArtifactsFor(String deviceId) async {
    await _controller.stopArtifacts(deviceId);
  }

  // --- New EEG-Derived Data Control Methods ---

  /// Start HSI precision measurement for a specific device
  Future<void> _startHsiPrecisionFor(String deviceId) async {
    await _controller.startHsiPrecision(deviceId);
  }

  /// Stop HSI precision measurement for a specific device
  Future<void> _stopHsiPrecisionFor(String deviceId) async {
    await _controller.stopHsiPrecision(deviceId);
  }

  /// Start band powers measurement for a specific device
  Future<void> _startBandPowersFor(String deviceId) async {
    await _controller.startBandPowers(deviceId);
  }

  /// Stop band powers measurement for a specific device
  Future<void> _stopBandPowersFor(String deviceId) async {
    await _controller.stopBandPowers(deviceId);
  }

  /// Start other EEG-derived measurements for a specific device
  Future<void> _startEegDerivedFor(String deviceId) async {
    await _controller.startEegDerived(deviceId);
  }

  /// Stop other EEG-derived measurements for a specific device
  Future<void> _stopEegDerivedFor(String deviceId) async {
    await _controller.stopEegDerived(deviceId);
  }

  /// Start quantization measurements for a specific device
  Future<void> _startQuantizationFor(String deviceId) async {
    await _controller.startQuantization(deviceId);
  }

  /// Stop quantization measurements for a specific device
  Future<void> _stopQuantizationFor(String deviceId) async {
    await _controller.stopQuantization(deviceId);
  }

  /// Build error display widget
  Widget _buildErrorDisplay() {
    if (_lastError == null) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.all(16.0),
      color: Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red[700]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error Occurred',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: Colors.red[700]),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() {
                      _lastError = null;
                      _lastErrorTime = null;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_lastError!, style: Theme.of(context).textTheme.bodyMedium),
            if (_lastErrorTime != null) ...[
              const SizedBox(height: 8),
              Text(
                'Time: ${_lastErrorTime!.toString().substring(11, 19)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
            ],
          ],
        ),
      ),
    );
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
            _buildErrorDisplay(), // ADD THIS LINE
            _buildDeviceList(),
            _buildSignalControls(),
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
              child: Text(
                _isInitialized ? 'SDK Initialized' : 'Initialize SDK',
              ),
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

  /// Initialize the Muse SDK.
  ///
  /// Attempts to initialize the native Muse SDK and updates the UI state
  /// based on the initialization result. This must be called before any
  /// device operations can be performed.
  ///
  /// Returns a Future that completes when initialization is finished.
  Future<void> _initializeSDK() async {
    final bool success = await _controller.initialize();
    if (mounted) {
      setState(() {
        _isInitialized = success;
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
                    icon: Icon(
                      _controller.isScanning ? Icons.stop : Icons.search,
                    ),
                    label: Text(
                      _controller.isScanning ? 'Stop Scan' : 'Start Scan',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _controller.isScanning
                          ? Colors.red
                          : Colors.blue,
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
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      leading: Icon(
                        _getDeviceIcon(device.connectionState),
                        color: _getDeviceColor(device.connectionState),
                        size: 32,
                      ),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.name,
                            style: Theme.of(context).textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${device.model} • ${device.address}',
                            style: Theme.of(context).textTheme.bodyMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                _getConnectionStatusIcon(
                                  device.connectionState,
                                ),
                                size: 16,
                                color: _getDeviceColor(device.connectionState),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Status: ${device.connectionState}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (device.connectionState == 'CONNECTED' &&
                              device.connectionStartTime != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Connected since: ${_formatDuration(DateTime.now().difference(device.connectionStartTime!))}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey[600]),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                      trailing: SizedBox(
                        width: 120, // Fixed width to prevent overflow
                        child: ElevatedButton(
                          onPressed: _getButtonOnPressed(device),
                          style: _getButtonStyle(device),
                          child: Text(
                            _getButtonText(device),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      onTap: () => _toggleDeviceExpansion(device.id),
                    ),
                    // Expandable details
                    if (_expandedDevices[device.id] ?? false)
                      _buildDeviceDetails(device),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Builds the signal control section
  Widget _buildSignalControls() {
    // Gather connected devices in current order
    final connected = _devices
        .where((d) => d.connectionState == 'CONNECTED')
        .toList();
    if (connected.isEmpty) return const SizedBox.shrink();

    return Column(
      children: connected.map((device) {
        final state =
            _deviceSignals[device.id] ?? DeviceSignalState(deviceId: device.id);
        return Card(
          margin: const EdgeInsets.all(16.0),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Signal Control • ${device.id}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      device.name,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // EEG row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: state.isSignalSupported('eeg')
                            ? 'Start/Stop EEG signal acquisition'
                            : 'EEG not supported by current preset: ${state.currentPreset ?? "None"}',
                        child: ElevatedButton.icon(
                          onPressed: state.isSignalSupported('eeg')
                              ? (state.isEegActive
                                    ? () => _stopEegFor(device.id)
                                    : () => _startEegFor(device.id))
                              : () => _showDisabledSignalTooltip(
                                  context,
                                  'EEG',
                                  state.currentPreset,
                                ), // Show tooltip when disabled
                          icon: Icon(
                            state.isEegActive ? Icons.stop : Icons.play_arrow,
                          ),
                          label: Text(
                            state.isEegActive ? 'Stop EEG' : 'Start EEG',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isEegActive
                                ? Colors.red
                                : (state.isSignalSupported('eeg')
                                      ? Colors.green
                                      : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'EEG',
                      state.eegCount,
                      state.isEegActive ? Colors.green : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // PPG row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: state.isSignalSupported('ppg')
                            ? 'Start/Stop PPG signal acquisition'
                            : 'PPG not supported by current preset: ${state.currentPreset ?? "None"}',
                        child: ElevatedButton.icon(
                          onPressed: state.isSignalSupported('ppg')
                              ? (state.isPpgActive
                                    ? () => _stopPpgFor(device.id)
                                    : () => _startPpgFor(device.id))
                              : null, // Disable button when not supported
                          icon: Icon(
                            state.isPpgActive ? Icons.stop : Icons.play_arrow,
                          ),
                          label: Text(
                            state.isPpgActive ? 'Stop PPG' : 'Start PPG',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isPpgActive
                                ? Colors.red
                                : (state.isSignalSupported('ppg')
                                      ? Colors.blue
                                      : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'PPG',
                      state.ppgCount,
                      state.isPpgActive ? Colors.blue : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // FNIR row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: state.isSignalSupported('optics')
                            ? 'Start/Stop FNIR (Optics) signal acquisition'
                            : 'FNIR (Optics) not supported by current preset: ${state.currentPreset ?? "None"}',
                        child: ElevatedButton.icon(
                          onPressed: state.isSignalSupported('optics')
                              ? (state.isFnirActive
                                    ? () => _stopFnirFor(device.id)
                                    : () => _startFnirFor(device.id))
                              : () => _showDisabledSignalTooltip(
                                  context,
                                  'FNIR (Optics)',
                                  state.currentPreset,
                                ), // Show tooltip when disabled
                          icon: Icon(
                            state.isFnirActive ? Icons.stop : Icons.play_arrow,
                          ),
                          label: Text(
                            state.isFnirActive ? 'Stop FNIR' : 'Start FNIR',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isFnirActive
                                ? Colors.red
                                : (state.isSignalSupported('optics')
                                      ? Colors.purple
                                      : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'FNIR',
                      state.fnirCount,
                      state.isFnirActive ? Colors.purple : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Quality Measurement Section Header
                Text(
                  'Quality Measurement',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),

                // EEG Quality row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: state.isEegActive
                            ? 'Start/Stop EEG quality measurement'
                            : 'EEG quality measurement requires EEG signal to be active',
                        child: ElevatedButton.icon(
                          onPressed: state.isEegActive
                              ? (state.isEegQualityActive
                                    ? () => _stopEegQualityFor(device.id)
                                    : () => _startEegQualityFor(device.id))
                              : null, // Disable when EEG signal is not active
                          icon: Icon(
                            state.isEegQualityActive
                                ? Icons.stop
                                : Icons.analytics,
                          ),
                          label: Text(
                            state.isEegQualityActive
                                ? 'Stop EEG Quality'
                                : 'Start EEG Quality',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isEegQualityActive
                                ? Colors.red
                                : (state.isEegActive
                                      ? Colors.teal
                                      : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'EEG Q',
                      state.eegQualityCount,
                      state.isEegQualityActive ? Colors.teal : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // PPG Quality row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: state.isPpgActive
                            ? 'Start/Stop PPG quality measurement'
                            : 'PPG quality measurement requires PPG signal to be active',
                        child: ElevatedButton.icon(
                          onPressed: state.isPpgActive
                              ? (state.isPpgQualityActive
                                    ? () => _stopPpgQualityFor(device.id)
                                    : () => _startPpgQualityFor(device.id))
                              : null, // Disable when PPG signal is not active
                          icon: Icon(
                            state.isPpgQualityActive
                                ? Icons.stop
                                : Icons.analytics,
                          ),
                          label: Text(
                            state.isPpgQualityActive
                                ? 'Stop PPG Quality'
                                : 'Start PPG Quality',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isPpgQualityActive
                                ? Colors.red
                                : (state.isPpgActive
                                      ? Colors.indigo
                                      : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'PPG Q',
                      state.ppgQualityCount,
                      state.isPpgQualityActive ? Colors.indigo : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Heart Quality row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: state.isPpgActive
                            ? 'Start/Stop heart rate quality measurement'
                            : 'Heart quality measurement requires PPG signal to be active',
                        child: ElevatedButton.icon(
                          onPressed: state.isPpgActive
                              ? (state.isPpgQualityActive
                                    ? () => _stopPpgQualityFor(device.id)
                                    : () => _startPpgQualityFor(device.id))
                              : null, // Disable when PPG signal is not active
                          icon: Icon(
                            state.isPpgQualityActive
                                ? Icons.stop
                                : Icons.favorite,
                          ),
                          label: Text(
                            state.isPpgQualityActive
                                ? 'Stop Heart Quality'
                                : 'Start Heart Quality',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isPpgQualityActive
                                ? Colors.red
                                : (state.isPpgActive
                                      ? Colors.pink
                                      : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'Heart Q',
                      state.heartQualityCount,
                      state.isPpgQualityActive ? Colors.pink : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Artifacts row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message:
                            'Start/Stop artifacts detection (headband, blink, jaw clench)',
                        child: ElevatedButton.icon(
                          onPressed: state.isArtifactsActive
                              ? () => _stopArtifactsFor(device.id)
                              : () => _startArtifactsFor(device.id),
                          icon: Icon(
                            state.isArtifactsActive
                                ? Icons.stop
                                : Icons.warning,
                          ),
                          label: Text(
                            state.isArtifactsActive
                                ? 'Stop Artifacts'
                                : 'Start Artifacts',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isArtifactsActive
                                ? Colors.red
                                : Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'Artifacts',
                      state.artifactsCount,
                      state.isArtifactsActive ? Colors.orange : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // fNIRS Quality row (aliased to artifacts)
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: state.isFnirActive
                            ? 'Start/Stop fNIRS quality measurement (backed by artifacts)'
                            : 'fNIRS quality measurement requires fNIRS signal to be active',
                        child: ElevatedButton.icon(
                          onPressed: state.isFnirActive
                              ? (state.isFnirQualityActive
                                    ? () => _stopFnirQualityFor(device.id)
                                    : () => _startFnirQualityFor(device.id))
                              : null, // Disable when fNIRS signal is not active
                          icon: Icon(
                            state.isFnirQualityActive
                                ? Icons.stop
                                : Icons.analytics,
                          ),
                          label: Text(
                            state.isFnirQualityActive
                                ? 'Stop fNIRS Quality'
                                : 'Start fNIRS Quality',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isFnirQualityActive
                                ? Colors.red
                                : (state.isFnirActive
                                      ? Colors.deepPurple
                                      : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'fNIRS Q',
                      state.artifactsCount,
                      state.isFnirQualityActive
                          ? Colors.deepPurple
                          : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // New EEG-Derived Data Section Header
                Text(
                  'EEG-Derived Data',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),

                // HSI Precision row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message:
                            'Start/Stop HSI precision measurement (headband fit quality)',
                        child: ElevatedButton.icon(
                          onPressed: state.isHsiPrecisionActive
                              ? () => _stopHsiPrecisionFor(device.id)
                              : () => _startHsiPrecisionFor(device.id),
                          icon: Icon(
                            state.isHsiPrecisionActive
                                ? Icons.stop
                                : Icons.fit_screen,
                          ),
                          label: Text(
                            state.isHsiPrecisionActive
                                ? 'Stop HSI Precision'
                                : 'Start HSI Precision',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isHsiPrecisionActive
                                ? Colors.red
                                : Colors.amber,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'HSI',
                      state.hsiPrecisionCount,
                      state.isHsiPrecisionActive ? Colors.amber : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Band Powers row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message:
                            'Start/Stop band powers measurement (Alpha, Beta, Delta, Gamma, Theta)',
                        child: ElevatedButton.icon(
                          onPressed: state.isBandPowersActive
                              ? () => _stopBandPowersFor(device.id)
                              : () => _startBandPowersFor(device.id),
                          icon: Icon(
                            state.isBandPowersActive ? Icons.stop : Icons.waves,
                          ),
                          label: Text(
                            state.isBandPowersActive
                                ? 'Stop Band Powers'
                                : 'Start Band Powers',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isBandPowersActive
                                ? Colors.red
                                : Colors.lightBlue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'Bands',
                      state.bandPowersCount,
                      state.isBandPowersActive ? Colors.lightBlue : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Quantization row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message:
                            'Start/Stop quantization measurements (EEG signal quality)',
                        child: ElevatedButton.icon(
                          onPressed: state.isQuantizationActive
                              ? () => _stopQuantizationFor(device.id)
                              : () => _startQuantizationFor(device.id),
                          icon: Icon(
                            state.isQuantizationActive
                                ? Icons.stop
                                : Icons.analytics,
                          ),
                          label: Text(
                            state.isQuantizationActive
                                ? 'Stop Quantization'
                                : 'Start Quantization',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isQuantizationActive
                                ? Colors.red
                                : Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'QUANT',
                      state.quantizationCount,
                      state.isQuantizationActive ? Colors.orange : Colors.grey,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Other EEG-Derived row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message:
                            'Start/Stop other EEG-derived measurements (notch filtered, variance)',
                        child: ElevatedButton.icon(
                          onPressed: state.isEegDerivedActive
                              ? () => _stopEegDerivedFor(device.id)
                              : () => _startEegDerivedFor(device.id),
                          icon: Icon(
                            state.isEegDerivedActive ? Icons.stop : Icons.tune,
                          ),
                          label: Text(
                            state.isEegDerivedActive
                                ? 'Stop EEG Derived'
                                : 'Start EEG Derived',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isEegDerivedActive
                                ? Colors.red
                                : Colors.lightGreen,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip(
                      'EEG D',
                      state.eegDerivedCount,
                      state.isEegDerivedActive ? Colors.lightBlue : Colors.grey,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _counterChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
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

  void Function()? _getButtonOnPressed(MuseDevice device) {
    if (device.connectionState == 'CONNECTED') {
      return () {
        _disconnectDevice(device);
      };
    } else if (device.connectionState == 'CONNECTING' ||
        device.connectionState == 'DISCONNECTING') {
      return null; // Disable button during transitions
    } else {
      return () {
        _connectDevice(device);
      };
    }
  }

  ButtonStyle _getButtonStyle(MuseDevice device) {
    if (device.connectionState == 'CONNECTED') {
      return ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      );
    } else if (device.connectionState == 'CONNECTING') {
      return ElevatedButton.styleFrom(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      );
    } else if (device.connectionState == 'DISCONNECTING') {
      return ElevatedButton.styleFrom(
        backgroundColor: Colors.red[300],
        foregroundColor: Colors.white,
      );
    } else {
      return ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      );
    }
  }

  String _getButtonText(MuseDevice device) {
    switch (device.connectionState) {
      case 'CONNECTED':
        return 'Disconnect';
      case 'CONNECTING':
        return 'Connecting...';
      case 'DISCONNECTING':
        return 'Disconnecting...';
      case 'DISCONNECTED':
      default:
        return 'Connect';
    }
  }

  IconData _getConnectionStatusIcon(String connectionState) {
    switch (connectionState) {
      case 'CONNECTED':
        return Icons.check_circle;
      case 'CONNECTING':
        return Icons.hourglass_empty;
      case 'DISCONNECTING':
        return Icons.hourglass_bottom;
      default:
        return Icons.radio_button_unchecked;
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m';
    } else {
      return '${duration.inSeconds}s';
    }
  }
}
