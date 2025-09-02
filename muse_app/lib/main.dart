/// Main entry point for the Muse EEG app.
/// Uses Flutter's MaterialApp to create a basic app with a home page that displays the status of the Muse EEG SDK.
/// Implements platform channel integration for device discovery and connection management.
library;

import 'package:flutter/material.dart';
import 'dart:async';
import 'services/muse_platform_channel.dart';
import 'services/logging_service.dart';
import 'models/muse_device.dart';
import 'models/device_info.dart';
import 'models/muse_error_event.dart';

// Removed: direct EventChannel usage here; handled inside MusePlatformChannel

void main() {
  // Initialize logging service for the app
  LoggingService().initialize(loggerName: 'MuseEEGApp');
  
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
  final LoggingService _log = LoggingService();
  bool _isInitialized = false;
  bool _isScanning = false;
  List<MuseDevice> _devices = [];
  String _status = 'Not initialized';
  String _scanStatus = 'Ready to scan';
  
  // ADD THESE NEW ERROR HANDLING PROPERTIES:
  String? _lastError;
  DateTime? _lastErrorTime;
  int _scanRetryCount = 0;
  static const int _maxScanRetries = 3;
  bool _isRecovering = false;

  // Auto-reconnect state tracking
  final Map<String, bool> _autoReconnectActive = {};
  final Map<String, int> _retryAttempts = {};
  final Map<String, int> _maxRetryAttempts = {};

  // Deprecated single-device signal state (replaced by per-device state)
  // Keeping minimal arrays for the legacy summary UI was removed.

  // Per-device signal state
  final Map<String, _DeviceSignalState> _deviceSignals = {};

  // Device expansion state for showing comprehensive details
  final Map<String, bool> _expandedDevices = {};

  void _ensureDeviceSignalState(String deviceId) {
    _deviceSignals.putIfAbsent(deviceId, () => _DeviceSignalState(deviceId: deviceId));
    
    // Fetch preset information for connected devices
    final device = _devices.firstWhere((d) => d.id == deviceId, orElse: () => throw StateError('Device not found'));
    if (device.connectionState == 'CONNECTED') {
      _fetchPresetInfo(deviceId);
    }
  }
  
  /// Fetch preset information for a device
  Future<void> _fetchPresetInfo(String deviceId) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return;
    
    try {
      // Fetch available presets and current preset in parallel
      final results = await Future.wait([
        _museChannel.getSupportedPresets(deviceId),
        _museChannel.getCurrentPreset(deviceId),
      ]);
      
      if (mounted) {
        setState(() {
          state.availablePresets = results[0] as List<PresetOption>;
          state.currentPreset = results[1] as String?;
          state.updateSignalSupport(state.availablePresets.firstWhere(
            (preset) => preset.name == state.currentPreset,
            orElse: () => PresetOption.fromMap({}),
          ));
        });
      }
    } catch (e) {
      _log.error('Failed to fetch preset info for device $deviceId: $e');
    }
  }
  
  /// Set preset for a device
  Future<void> _setPreset(String deviceId, String presetName) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return;
    
    final previousPreset = state.currentPreset;
    
    // Optimistically update UI
    setState(() {
      state.isApplyingPreset = true;
    });
    
    try {
      final success = await _museChannel.setPreset(deviceId, presetName);
      
      if (mounted) {
        if (success) {
          setState(() {
            state.currentPreset = presetName;
            state.isApplyingPreset = false;
            state.updateSignalSupport(state.availablePresets.firstWhere(
              (preset) => preset.name == state.currentPreset,
              orElse: () => PresetOption.fromMap({}),
            ));
          });
          
          // Automatically stop signals that are no longer supported
          final newPreset = state.availablePresets.firstWhere(
            (preset) => preset.name == presetName,
            orElse: () => PresetOption.fromMap({}),
          );
          await _stopUnsupportedSignals(deviceId, newPreset);
          
          // Optionally refresh current preset from device
          _fetchPresetInfo(deviceId);
        } else {
          // Revert on failure
          setState(() {
            state.currentPreset = previousPreset;
            state.isApplyingPreset = false;
          });
          
          // Show error message
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to set preset: $presetName'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          state.currentPreset = previousPreset;
          state.isApplyingPreset = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error setting preset: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _ensureDeviceSubscriptions(String deviceId) {
    final state = _deviceSignals[deviceId];
    if (state == null) return;
    // Avoid duplicate subscriptions
    state.eegSub ??= _museChannel.eegStreamFor(deviceId).listen((data) {
      state.eegCount++;
      setState(() {});
    });
    state.ppgSub ??= _museChannel.ppgStreamFor(deviceId).listen((data) {
      state.ppgCount++;
      setState(() {});
    });
    state.fnirSub ??= _museChannel.fnirStreamFor(deviceId).listen((data) {
      state.fnirCount++;
      setState(() {});
    });
    
    // Quality measurement stream subscriptions
    state.eegQualitySub ??= _museChannel.eegQualityStreamFor(deviceId).listen((data) {
      state.eegQualityCount++;
      setState(() {});
    });
    state.ppgQualitySub ??= _museChannel.ppgQualityStreamFor(deviceId).listen((data) {
      state.ppgQualityCount++;
      setState(() {});
    });
    state.heartQualitySub ??= _museChannel.heartQualityStreamFor(deviceId).listen((data) {
      state.heartQualityCount++;
      setState(() {});
    });
    state.artifactsSub ??= _museChannel.artifactsStreamFor(deviceId).listen((data) {
      state.artifactsCount++;
      setState(() {});
    });
    
    // New EEG-derived data stream subscriptions
    state.hsiPrecisionSub ??= _museChannel.hsiPrecisionStreamFor(deviceId).listen((data) {
      state.hsiPrecisionCount++;
      setState(() {});
    });
    state.bandPowersSub ??= _museChannel.bandPowersStreamFor(deviceId).listen((data) {
      state.bandPowersCount++;
      setState(() {});
    });
    state.eegDerivedSub ??= _museChannel.eegDerivedStreamFor(deviceId).listen((data) {
      state.eegDerivedCount++;
      setState(() {});
    });
  }

  /// Toggle the expansion state of a device to show/hide comprehensive details
  void _toggleDeviceExpansion(String deviceId) {
    setState(() {
      _expandedDevices[deviceId] = !(_expandedDevices[deviceId] ?? false);
    });
    
    // Fetch preset info when expanding device details
    if (_expandedDevices[deviceId] ?? false) {
      _fetchPresetInfo(deviceId);
    }
  }

  void _teardownDeviceSubscriptions(String deviceId) {
    final state = _deviceSignals[deviceId];
    if (state == null) return;
    state.eegSub?.cancel();
    state.ppgSub?.cancel();
    state.fnirSub?.cancel();
    state.eegSub = null;
    state.ppgSub = null;
    state.fnirSub = null;
    
    // Cancel quality measurement stream subscriptions
    state.eegQualitySub?.cancel();
    state.ppgQualitySub?.cancel();
    state.heartQualitySub?.cancel();
    state.artifactsSub?.cancel();
    state.eegQualitySub = null;
    state.ppgQualitySub = null;
    state.heartQualitySub = null;
    state.artifactsSub = null;
    
    // Cancel new EEG-derived data stream subscriptions
    state.hsiPrecisionSub?.cancel();
    state.bandPowersSub?.cancel();
    state.eegDerivedSub?.cancel();
    state.hsiPrecisionSub = null;
    state.bandPowersSub = null;
    state.eegDerivedSub = null;
  }

  /// Build the comprehensive device details widget
  Widget _buildDeviceDetails(MuseDevice device) {
    return FutureBuilder<DeviceInfo?>(
      future: _museChannel.getDeviceInfo(device.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        if (snapshot.hasData && snapshot.data != null) {
          final deviceInfo = snapshot.data!;
          return _buildComprehensiveDeviceInfo(deviceInfo, device.id);
        }
        
        return const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Unable to load device details'),
        );
      },
    );
  }

  /// Build the comprehensive device information display
  Widget _buildComprehensiveDeviceInfo(DeviceInfo deviceInfo, String deviceId) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoSection('Identity', [
            _buildInfoRow('Device ID', deviceInfo.deviceId),
            _buildInfoRow('Family', deviceInfo.family),
          ]),
          _buildInfoSection('Firmware', [
            _buildInfoRow('Version', deviceInfo.firmwareVersion ?? 'Unknown'),
            _buildInfoRow('Build', deviceInfo.firmwareBuild ?? 'Unknown'),
            _buildInfoRow('Type', deviceInfo.firmwareType ?? 'Unknown'),
          ]),
          _buildInfoSection('Configuration', [
            _buildInfoRow('Serial Number', deviceInfo.serialNumber ?? 'Unknown'),
            _buildInfoRow('Sampling Rate', '${deviceInfo.samplingFrequencyHz?.toStringAsFixed(0)} Hz'),
            _buildInfoRow('Gain', deviceInfo.gain?.toStringAsFixed(2) ?? 'Unknown'),
          ]),
          _buildPresetSection(deviceId),
          _buildInfoSection('Battery', [
            _buildBatteryIndicator(deviceInfo.batteryPercent),
          ]),
          _buildInfoSection('EEG Channels', [
            _buildChannelGrid(deviceInfo.eegChannels),
          ]),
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
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  /// Build a battery indicator widget
  Widget _buildBatteryIndicator(double? batteryPercent) {
    if (batteryPercent == null) {
      return _buildInfoRow('Level', 'Unknown');
    }
    
    final color = batteryPercent > 50 ? Colors.green : 
                  batteryPercent > 20 ? Colors.orange : Colors.red;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              'Level',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Icon(
                  Icons.battery_full,
                  color: color,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  '${batteryPercent.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build a channel grid widget
  Widget _buildChannelGrid(List<String> channels) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            SizedBox(
              width: 120,
              child: Text(
              'Channels',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              children: channels.map((channel) => Chip(
                label: Text(channel),
                backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                labelStyle: TextStyle(
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                  fontSize: 12,
                ),
              )).toList(),
            ),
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
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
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
                  onChanged: state.isApplyingPreset ? null : (PresetOption? newPreset) {
                    if (newPreset != null && newPreset.name != state.currentPreset) {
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
                      _buildSignalBadge('OPT', state.isSignalSupported('optics')),
                      _buildSignalBadge('THERM', state.isSignalSupported('thermistor')),
                      _buildSignalBadge('HSI', state.isSignalSupported('hsi_precision')),
                      _buildSignalBadge('BANDS', state.isSignalSupported('band_powers')),
                      _buildSignalBadge('EEG-D', state.isSignalSupported('eeg_derived')),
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
  void _showDisabledSignalTooltip(BuildContext context, String signalType, String? currentPreset) {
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

  /// Validate if a signal can be started for a device based on current preset
  bool _canStartSignal(String deviceId, String signalType) {
    final state = _deviceSignals[deviceId];
    if (state == null) return false;
    
    return state.isSignalSupported(signalType);
  }

  /// Show error message when trying to start an unsupported signal
  void _showUnsupportedSignalError(BuildContext context, String signalType, String? currentPreset) {
    final presetName = currentPreset ?? "None";
    final message = 'Cannot start $signalType: not supported by current preset ($presetName)';
    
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

  /// Automatically stop signals that are no longer supported by the current preset
  Future<void> _stopUnsupportedSignals(String deviceId, PresetOption newPreset) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return;

    try {
      _log.info('Checking for unsupported signals after preset change to ${newPreset.name} for device $deviceId');
      
      // Stop EEG if no longer supported
      if (state.isEegActive && !newPreset.supportsEeg) {
        _log.info('Stopping EEG for $deviceId: no longer supported by preset ${newPreset.name}');
        await _museChannel.stopEeg(deviceId);
        setState(() {
          state.isEegActive = false;
        });
        
        // Show notification to user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('EEG stopped: not supported by preset ${newPreset.name}'),
              backgroundColor: Colors.orange[700],
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }

      // Stop PPG if no longer supported
      if (state.isPpgActive && !newPreset.supportsPpg) {
        _log.info('Stopping PPG for $deviceId: no longer supported by preset ${newPreset.name}');
        await _museChannel.stopPpg(deviceId);
        setState(() {
          state.isPpgActive = false;
        });
        
        // Show notification to user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('PPG stopped: not supported by preset ${newPreset.name}'),
              backgroundColor: Colors.orange[700],
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }

      // Stop FNIR if no longer supported
      if (state.isFnirActive && !newPreset.supportsOptics) {
        _log.info('Stopping FNIR for $deviceId: no longer supported by preset ${newPreset.name}');
        await _museChannel.stopFnir(deviceId);
        setState(() {
          state.isFnirActive = false;
        });
        
        // Show notification to user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('FNIR stopped: not supported by preset ${newPreset.name}'),
              backgroundColor: Colors.orange[700],
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      _log.error('Failed to stop unsupported signals for device $deviceId: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _setupEventListeners();
  }

  void _setupEventListeners() {
    // Enhanced error handling for error events
    _museChannel.errorEventsStream.listen(
      (eventString) {
        _handleError('Platform Error: $eventString');
      },
      onError: (error) {
        _handleError('Stream Error: $error');
      },
    );

    // Listen to typed error events for auto-reconnect
    _museChannel.errorStream.listen(
      (errorEvent) {
        _handleTypedError(errorEvent);
      },
      onError: (error) {
        _log.error('Error stream error: $error');
      },
    );

    // Listen to all events from the platform
    _museChannel.eventsStream.listen(
      (event) {
        _handleEvent(event);
      },
      onError: (error) {
        _handleError('Event Stream Error: $error');
      },
    );

    // Per-device stream subscriptions are managed on connection events
  }

  /// Centralized error handling with recovery logic
  void _handleError(String errorMessage, {bool isRecoverable = true}) {
    setState(() {
      _lastError = errorMessage;
      _lastErrorTime = DateTime.now();
      _status = errorMessage;
      
      // Auto-recovery for scan errors
      if (isRecoverable && _isScanning && _scanRetryCount < _maxScanRetries) {
        _scheduleScanRetry();
      }
    });
    
    // Log error for debugging
    _log.error('Muse App Error: $errorMessage');
  }

  /// Handle typed error events for auto-reconnect
  void _handleTypedError(MuseErrorEvent errorEvent) {
    final deviceId = errorEvent.deviceId;
    if (deviceId == null) return;

    // Handle connection-related errors that should trigger auto-reconnect
    if (errorEvent.operation == 'connect' && 
        (errorEvent.code == 'CONNECT_TIMEOUT' || errorEvent.code == 'CONNECT_FAILURE')) {
      
      // Start auto-reconnect if not already active
      if (!(_autoReconnectActive[deviceId] ?? false)) {
        _startAutoReconnect(deviceId);
      }
    }

    // Log the error
    _log.error('Typed Error: ${errorEvent.code} - ${errorEvent.message} for device $deviceId');
  }

  /// Start auto-reconnect for a device
  void _startAutoReconnect(String deviceId) {
    if (_autoReconnectActive[deviceId] ?? false) return;

    setState(() {
      _autoReconnectActive[deviceId] = true;
      _retryAttempts[deviceId] = 0;
      _maxRetryAttempts[deviceId] = 3;
    });

    // Start auto-reconnect with default config (3 attempts, 1s base delay)
    _museChannel.startAutoReconnect(deviceId);

    // Listen for retry attempts to update UI attempt counters
    _museChannel.retryAttemptsStream
        .where((a) => a.deviceId == deviceId)
        .listen((attempt) {
      setState(() {
        _retryAttempts[deviceId] = attempt.attemptNumber - 1; // button shows +1
      });
    });
    
    _log.info('Started auto-reconnect for device $deviceId');
  }

  /// Stop auto-reconnect for a device
  void _stopAutoReconnect(String deviceId) {
    if (!(_autoReconnectActive[deviceId] ?? false)) return;

    setState(() {
      _autoReconnectActive[deviceId] = false;
      _retryAttempts[deviceId] = 0;
      _maxRetryAttempts[deviceId] = 0;
    });

    _museChannel.stopAutoReconnect(deviceId);
    
    _log.info('Stopped auto-reconnect for device $deviceId');
  }

  /// Schedule automatic scan retry with exponential backoff
  void _scheduleScanRetry() {
    if (_scanRetryCount >= _maxScanRetries) {
      _handleError('Scan failed after $_maxScanRetries attempts. Please try manually.', isRecoverable: false);
      return;
    }

    setState(() {
      _isRecovering = true;
      _scanStatus = 'Retrying scan... (${_scanRetryCount + 1}/$_maxScanRetries)';
    });

    // Exponential backoff: 1s, 2s, 4s
    final delay = Duration(seconds: 1 << _scanRetryCount);
    
    Future.delayed(delay, () async {
      if (mounted && _isScanning) {
        try {
          await _museChannel.startDeviceScan();
          _scanRetryCount = 0; // Reset on success
        } catch (e) {
          _scanRetryCount++;
          _scheduleScanRetry();
        }
      }
    });
  }

  /// Enhanced event handling with error recovery
  void _handleEvent(dynamic event) {
    try {
      if (event is Map) {
        // Convert Map<Object?, Object?> to Map<String, dynamic> if needed
        final Map<String, dynamic> safeEvent = event is Map<String, dynamic> 
            ? event 
            : Map<String, dynamic>.fromEntries(
                event.entries.map((entry) => MapEntry(
                  entry.key.toString(),
                  entry.value,
                )),
              );
        
        final eventType = safeEvent['type'] as String?;
        
        switch (eventType) {
          case 'deviceDiscovery':
            _handleDeviceDiscovery(safeEvent);
            break;
            
          case 'scanStatus':
            _handleScanStatus(safeEvent);
            break;
            
          case 'connectionStatus':
            _handleConnectionStatus(safeEvent);
            break;
            
          case 'connectionError':
          case 'scanError':
          case 'discoveryError':
            _handleOperationError(safeEvent);
            break;
            
          case 'dataPacket':
            // Signal/quality data is handled by stream APIs; ignore here to avoid log spam
            break;
            
          default:
            _log.warn('Unknown event type: $eventType');
        }
      }
    } catch (e) {
      _handleError('Event processing error: $e');
    }
  }

  /// Handle device discovery events with error recovery
  void _handleDeviceDiscovery(Map<String, dynamic> event) {
    try {
      final data = event['data'];
      if (data is! Map) {
        _log.warn('Device discovery data is not a Map: $data');
        return;
      }
      
      // Convert data to Map<String, dynamic> if needed
      final Map<String, dynamic> safeData = data is Map<String, dynamic> 
          ? data 
          : Map<String, dynamic>.fromEntries(
              data.entries.map((entry) => MapEntry(
                entry.key.toString(),
                entry.value,
              )),
            );
      
      final devices = safeData['devices'] as List<dynamic>? ?? [];
      final scanActive = safeData['scanActive'] as bool? ?? false;
      
      setState(() {
        _devices = devices.map((device) {
          // Convert each device to Map<String, dynamic> before passing to MuseDevice.fromMap
          if (device is Map<String, dynamic>) {
            return MuseDevice.fromMap(device);
          } else if (device is Map) {
            final safeDevice = Map<String, dynamic>.fromEntries(
              device.entries.map((entry) => MapEntry(
                entry.key.toString(),
                entry.value,
              )),
            );
            return MuseDevice.fromMap(safeDevice);
          } else {
            _log.warn('Device is not a Map: $device');
            return null;
          }
        }).where((device) => device != null).cast<MuseDevice>().toList();
        
        _isScanning = scanActive;
        _scanStatus = 'Found ${_devices.length} devices';
        _scanRetryCount = 0; // Reset retry count on successful discovery
        _isRecovering = false;
      });
    } catch (e) {
      _handleError('Device discovery processing error: $e');
    }
  }

  /// Handle scan status events with error recovery
  void _handleScanStatus(Map<String, dynamic> event) {
    try {
      final data = event['data'];
      if (data is! Map) {
        _log.warn('Scan status data is not a Map: $data');
        return;
      }
      
      // Convert data to Map<String, dynamic> if needed
      final Map<String, dynamic> safeData = data is Map<String, dynamic> 
          ? data 
          : Map<String, dynamic>.fromEntries(
              data.entries.map((entry) => MapEntry(
                entry.key.toString(),
                entry.value,
              )),
            );
      
      final status = safeData['status'] as String;
      final message = safeData['message'] as String;
      
      setState(() {
        _isScanning = status == 'started';
        _scanStatus = message;
        
        if (status == 'started') {
          _scanRetryCount = 0; // Reset retry count when scan starts
          _isRecovering = false;
        }
      });
    } catch (e) {
      _handleError('Scan status processing error: $e');
    }
  }

  /// Handle connection status events with error recovery
  void _handleConnectionStatus(Map<String, dynamic> event) {
    try {
      // Event already typed as Map<String, dynamic>
      final Map<String, dynamic> safeEvent = event;
      
      final data = safeEvent['data'];
      if (data is! Map) {
        _log.warn('Connection status data is not a Map: $data');
        return;
      }
      
      // Convert data to Map<String, dynamic> if needed
      final Map<String, dynamic> safeData = data is Map<String, dynamic> 
          ? data 
          : Map<String, dynamic>.fromEntries(
              data.entries.map((entry) => MapEntry(
                entry.key.toString(),
                entry.value,
              )),
            );
      
      final deviceId = safeData['id'] as String;
      final connectionState = safeData['connectionState'] as String;
      
      // Add debug logging
      _log.info('Connection status received: $connectionState for device $deviceId');
      _log.info('Raw connection status data: $safeData');
      
      setState(() {
        final deviceIndex = _devices.indexWhere((d) => d.id == deviceId);
        if (deviceIndex != -1) {
          _devices[deviceIndex] = _devices[deviceIndex].copyWith(
            connectionState: connectionState,
            isConnected: connectionState == 'CONNECTED',
            // Add connection timestamps
            connectionStartTime: connectionState == 'CONNECTED' 
                ? DateTime.now() 
                : _devices[deviceIndex].connectionStartTime,
            lastConnectionTime: DateTime.now(),
          );
          
          // Update status message
          if (connectionState == 'CONNECTED') {
            _status = 'Connected to ${_devices[deviceIndex].name}';
            // Stop auto-reconnect when device successfully connects
            _stopAutoReconnect(deviceId);
          } else if (connectionState == 'DISCONNECTED') {
            _status = 'Disconnected from ${_devices[deviceIndex].name}';
          } else if (connectionState == 'CONNECTING') {
            _status = 'Connecting to ${_devices[deviceIndex].name}...';
          } else if (connectionState == 'DISCONNECTING') {
            _status = 'Disconnecting from ${_devices[deviceIndex].name}...';
          }
          
          _log.info('Device ${_devices[deviceIndex].name} state updated to: $connectionState');
        } else {
          _log.warn('Device with ID $deviceId not found in device list');
        }

        // Maintain per-device signal state and subscriptions
        if (connectionState == 'CONNECTED') {
          _ensureDeviceSignalState(deviceId);
          _ensureDeviceSubscriptions(deviceId);
        } else if (connectionState == 'DISCONNECTED') {
          _teardownDeviceSubscriptions(deviceId);
          _deviceSignals.remove(deviceId);
        }
      });
    } catch (e) {
      _handleError('Connection status processing error: $e');
    }
  }

  /// Handle operation errors with recovery suggestions
  void _handleOperationError(Map<String, dynamic> event) {
    try {
      final dataVal = event['data'];
      if (dataVal is! Map) {
        _log.warn('Operation error data is not a Map: $dataVal');
        return;
      }
      final Map<String, dynamic> data = dataVal is Map<String, dynamic>
          ? dataVal
          : Map<String, dynamic>.fromEntries(
              dataVal.entries.map((entry) => MapEntry(
                    entry.key.toString(),
                    entry.value,
                  )),
            );
      final error = data['error'] as String? ?? 'Unknown error';
      final details = data['details'] as String?;
      
      String userMessage = error == 'Unknown error'
          ? 'Error occurred while connecting to the device'
          : error;
      
      // Provide friendlier message for common codes
      final code = (data['code'] as String?)?.toUpperCase();
      if (code == 'CONNECT_FAILURE' || code == 'DEVICE_NOT_FOUND') {
        userMessage = 'Device not found. Please make sure your device is on and in pairing mode';
      }
      if (details != null) {
        userMessage += '\n\nDetails: $details';
      }
      
      // Add recovery suggestions based on error type
      if (error.toLowerCase().contains('scan')) {
        userMessage += '\n\nSuggestion: Try stopping and restarting the scan.';
      } else if (error.toLowerCase().contains('connection')) {
        userMessage += '\n\nSuggestion: Check if the device is still nearby and try reconnecting.';
      } else if (error.toLowerCase().contains('permission')) {
        userMessage += '\n\nSuggestion: Grant the required permissions in device settings.';
      }
      
      _handleError(userMessage, isRecoverable: true);
    } catch (e) {
      _handleError('Error processing operation error: $e');
    }
  }

  /// Enhanced scan toggle with error recovery
  Future<void> _toggleScan() async {
    if (!_isInitialized) {
      _handleError('Please initialize SDK first', isRecoverable: false);
      return;
    }

    try {
      if (_isScanning) {
        await _museChannel.stopDeviceScan();
        setState(() {
          _scanRetryCount = 0; // Reset retry count when manually stopping
          _isRecovering = false;
        });
      } else {
        await _museChannel.startDeviceScan();
      }
    } catch (e) {
      _handleError('Scan operation failed: $e');
    }
  }

  /// Enhanced device connection with error recovery
  Future<void> _connectDevice(MuseDevice device) async {
    try {
      _log.info('Initiating connection to device: ${device.name} (${device.id})');
      
      // Update device state immediately to show connecting
      setState(() {
        final deviceIndex = _devices.indexWhere((d) => d.id == device.id);
        if (deviceIndex != -1) {
          _devices[deviceIndex] = _devices[deviceIndex].copyWith(
            connectionState: 'CONNECTING',
            isConnected: false,
          );
        }
        _status = 'Connecting to ${device.name}...';
      });
      
      _log.info('Calling native connectDevice for device: ${device.id}');
      await _museChannel.connectDevice(device.id);
      _log.info('Native connectDevice completed for device: ${device.id}');
      
      // Note: Don't update state here - wait for connection status event
      // The native layer will send the actual connection state
    } catch (e) {
      _log.error('Connection failed for device ${device.id}: $e');
      
      // Start auto-reconnect for this device
      _startAutoReconnect(device.id);
      
      // Revert to previous state on error
      setState(() {
        final deviceIndex = _devices.indexWhere((d) => d.id == device.id);
        if (deviceIndex != -1) {
          _devices[deviceIndex] = _devices[deviceIndex].copyWith(
            connectionState: 'DISCONNECTED',
            isConnected: false,
          );
        }
      });
      _handleError('Connection failed: $e\n\nSuggestion: Ensure the device is nearby and not connected to another app.');
    }
  }

  /// Enhanced device disconnection with error recovery
  Future<void> _disconnectDevice(MuseDevice device) async {
    try {
      // Stop auto-reconnect for this device
      _stopAutoReconnect(device.id);
      
      // Update device state immediately to show disconnecting
      setState(() {
        final deviceIndex = _devices.indexWhere((d) => d.id == device.id);
        if (deviceIndex != -1) {
          _devices[deviceIndex] = _devices[deviceIndex].copyWith(
            connectionState: 'DISCONNECTING',
            isConnected: false,
          );
        }
        _status = 'Disconnecting from ${device.name}...';
      });
      
      await _museChannel.disconnectDevice(device.id);
      
      // Note: Don't update state here - wait for connection status event
    } catch (e) {
      // Revert to previous state on error
      setState(() {
        final deviceIndex = _devices.indexWhere((d) => d.id == device.id);
        if (deviceIndex != -1) {
          _devices[deviceIndex] = _devices[deviceIndex].copyWith(
            connectionState: 'CONNECTED',
            isConnected: true,
          );
        }
      });
      _handleError('Disconnection failed: $e\n\nSuggestion: Try force-closing the app if the device remains connected.');
    }
  }

  // --- Signal Control Methods ---
  // Per-device helpers and transmission toggling
  Future<bool> _ensureTxOn(String deviceId) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return false;
    if (state.dataTxEnabled) return true;
    final ok = await _museChannel.startDataStream(deviceId);
    if (ok) setState(() { state.dataTxEnabled = true; });
    return ok;
  }

  Future<void> _maybeTxOff(String deviceId) async {
    final state = _deviceSignals[deviceId];
    if (state == null) return;
    if (!state.isEegActive && !state.isPpgActive && !state.isFnirActive && state.dataTxEnabled) {
      final ok = await _museChannel.stopDataStream(deviceId);
      if (ok) setState(() { state.dataTxEnabled = false; });
    }
  }

  Future<void> _startEegFor(String deviceId) async {
    try {
      // Validate signal support before starting
      if (!_canStartSignal(deviceId, 'eeg')) {
        final state = _deviceSignals[deviceId];
        _showUnsupportedSignalError(context, 'EEG', state?.currentPreset);
        return;
      }
      
      _log.info('Starting EEG for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _museChannel.startEeg(deviceId);
      if (ok) {
        setState(() {
          final state = _deviceSignals[deviceId];
          if (state != null) {
            state.isEegActive = true;
            state.eegCount = 0;
          }
        });
      }
    } catch (e) {
      _log.error('Failed to start EEG for device $deviceId: $e');
    }
  }

  Future<void> _stopEegFor(String deviceId) async {
    _log.info('Stopping EEG for $deviceId');
    final ok = await _museChannel.stopEeg(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isEegActive = false; });
      await _maybeTxOff(deviceId);
    }
  }

  Future<void> _startPpgFor(String deviceId) async {
    try {
      // Validate signal support before starting
      if (!_canStartSignal(deviceId, 'ppg')) {
        final state = _deviceSignals[deviceId];
        _showUnsupportedSignalError(context, 'PPG', state?.currentPreset);
        return;
      }
      
      _log.info('Starting PPG for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _museChannel.startPpg(deviceId);
      if (ok) {
        setState(() {
          final state = _deviceSignals[deviceId];
          if (state != null) {
            state.isPpgActive = true;
            state.ppgCount = 0;
          }
        });
      }
    } catch (e) {
      _log.error('Failed to start PPG for device $deviceId: $e');
    }
  }

  Future<void> _stopPpgFor(String deviceId) async {
    _log.info('Stopping PPG for $deviceId');
    final ok = await _museChannel.stopPpg(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isPpgActive = false; });
      await _maybeTxOff(deviceId);
    }
  }

  Future<void> _startFnirFor(String deviceId) async {
    try {
      // Validate signal support before starting
      if (!_canStartSignal(deviceId, 'optics')) {
        final state = _deviceSignals[deviceId];
        _showUnsupportedSignalError(context, 'FNIR (Optics)', state?.currentPreset);
        return;
      }
      
      _log.info('Starting FNIR for $deviceId');
      if (!await _ensureTxOn(deviceId)) return;
      final ok = await _museChannel.startFnir(deviceId);
      if (ok) {
        setState(() {
          final state = _deviceSignals[deviceId];
          if (state != null) {
            state.isFnirActive = true;
            state.fnirCount = 0;
          }
        });
      }
    } catch (e) {
      _log.error('Failed to start FNIR for device $deviceId: $e');
    }
  }

  Future<void> _stopFnirFor(String deviceId) async {
    _log.info('Stopping FNIR for $deviceId');
    final ok = await _museChannel.stopFnir(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isFnirActive = false; });
      await _maybeTxOff(deviceId);
    }
  }

  // --- Quality measurement controls ---
  Future<void> _startEegQualityFor(String deviceId) async {
    try {
      _log.info('Starting EEG quality measurement for $deviceId');
      final ok = await _museChannel.startEegQuality(deviceId);
      if (ok) {
        setState(() {
          final state = _deviceSignals[deviceId];
          if (state != null) {
            state.isEegQualityActive = true;
            state.eegQualityCount = 0;
          }
        });
      }
    } catch (e) {
      _log.error('Failed to start EEG quality measurement for device $deviceId: $e');
    }
  }

  Future<void> _stopEegQualityFor(String deviceId) async {
    _log.info('Stopping EEG quality measurement for $deviceId');
    final ok = await _museChannel.stopEegQuality(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isEegQualityActive = false; });
    }
  }

  Future<void> _startPpgQualityFor(String deviceId) async {
    try {
      _log.info('Starting PPG quality measurement for $deviceId');
      final ok = await _museChannel.startPpgQuality(deviceId);
      if (ok) {
        setState(() {
          final state = _deviceSignals[deviceId];
          if (state != null) {
            state.isPpgQualityActive = true;
            state.ppgQualityCount = 0;
          }
        });
      }
    } catch (e) {
      _log.error('Failed to start PPG quality measurement for device $deviceId: $e');
    }
  }

  Future<void> _stopPpgQualityFor(String deviceId) async {
    _log.info('Stopping PPG quality measurement for $deviceId');
    final ok = await _museChannel.stopPpgQuality(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isPpgQualityActive = false; });
    }
  }

  Future<void> _startFnirQualityFor(String deviceId) async {
    try {
      _log.info('Starting fNIRS quality measurement for $deviceId');
      final ok = await _museChannel.startFnirQuality(deviceId);
      if (ok) {
        setState(() {
          final state = _deviceSignals[deviceId];
          if (state != null) {
            state.isFnirQualityActive = true;
            // Note: fNIRS quality is backed by artifacts, so we don't reset artifactsCount
          }
        });
      }
    } catch (e) {
      _log.error('Failed to start fNIRS quality measurement for device $deviceId: $e');
    }
  }

  Future<void> _stopFnirQualityFor(String deviceId) async {
    _log.info('Stopping fNIRS quality measurement for $deviceId');
    final ok = await _museChannel.stopFnirQuality(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isFnirQualityActive = false; });
    }
  }

  Future<void> _startArtifactsFor(String deviceId) async {
    try {
      _log.info('Starting artifacts detection for $deviceId');
      final ok = await _museChannel.startArtifacts(deviceId);
      if (ok) {
        setState(() {
          final state = _deviceSignals[deviceId];
          if (state != null) {
            state.isArtifactsActive = true;
            state.artifactsCount = 0;
          }
        });
      }
    } catch (e) {
      _log.error('Failed to start artifacts detection for device $deviceId: $e');
    }
  }

  Future<void> _stopArtifactsFor(String deviceId) async {
    _log.info('Stopping artifacts detection for $deviceId');
    final ok = await _museChannel.stopArtifacts(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isArtifactsActive = false; });
    }
  }

  // --- New EEG-Derived Data Control Methods ---

  /// Start HSI precision measurement for a specific device
  Future<void> _startHsiPrecisionFor(String deviceId) async {
    try {
      _log.info('Starting HSI precision measurement for $deviceId');
      final ok = await _museChannel.startHsiPrecision(deviceId);
      if (ok) {
        setState(() { _deviceSignals[deviceId]?.isHsiPrecisionActive = true; });
        _log.info('Started HSI precision measurement for device $deviceId');
      }
    } catch (e) {
      _log.error('Failed to start HSI precision measurement for device $deviceId: $e');
    }
  }

  /// Stop HSI precision measurement for a specific device
  Future<void> _stopHsiPrecisionFor(String deviceId) async {
    _log.info('Stopping HSI precision measurement for $deviceId');
    final ok = await _museChannel.stopHsiPrecision(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isHsiPrecisionActive = false; });
    }
  }

  /// Start band powers measurement for a specific device
  Future<void> _startBandPowersFor(String deviceId) async {
    try {
      _log.info('Starting band powers measurement for $deviceId');
      final ok = await _museChannel.startBandPowers(deviceId);
      if (ok) {
        setState(() { _deviceSignals[deviceId]?.isBandPowersActive = true; });
        _log.info('Started band powers measurement for device $deviceId');
      }
    } catch (e) {
      _log.error('Failed to start band powers measurement for device $deviceId: $e');
    }
  }

  /// Stop band powers measurement for a specific device
  Future<void> _stopBandPowersFor(String deviceId) async {
    _log.info('Stopping band powers measurement for $deviceId');
    final ok = await _museChannel.stopBandPowers(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isBandPowersActive = false; });
    }
  }

  /// Start other EEG-derived measurements for a specific device
  Future<void> _startEegDerivedFor(String deviceId) async {
    try {
      _log.info('Starting EEG-derived measurements for $deviceId');
      final ok = await _museChannel.startEegDerived(deviceId);
      if (ok) {
        setState(() { _deviceSignals[deviceId]?.isEegDerivedActive = true; });
        _log.info('Started EEG-derived measurements for device $deviceId');
      }
    } catch (e) {
      _log.error('Failed to start EEG-derived measurements for device $deviceId: $e');
    }
  }

  /// Stop other EEG-derived measurements for a specific device
  Future<void> _stopEegDerivedFor(String deviceId) async {
    _log.info('Stopping EEG-derived measurements for $deviceId');
    final ok = await _museChannel.stopEegDerived(deviceId);
    if (ok) {
      setState(() { _deviceSignals[deviceId]?.isEegDerivedActive = false; });
    }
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.red[700],
                    ),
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
            Text(
              _lastError!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (_lastErrorTime != null) ...[
              const SizedBox(height: 8),
              Text(
                'Time: ${_lastErrorTime!.toString().substring(11, 19)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ],
            if (_isRecovering) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[400]!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    (() {
                      // Show attempt number if any auto-reconnect is active
                      String label = 'Attempting automatic reconnection...';
                      final activeIds = _autoReconnectActive.entries
                          .where((e) => e.value)
                          .map((e) => e.key)
                          .toList();
                      if (activeIds.isNotEmpty) {
                        final id = activeIds.first;
                        final currentAttempt = (_retryAttempts[id] ?? 0) + 1;
                        final maxAttempts = _maxRetryAttempts[id] ?? 3;
                        // TODO: (low) Connection attempts are not updated in the UI. Need to check they really happen.
                        label = 'Attempting automatic reconnection...';
                      }
                      return label;
                    })(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.blue[700],
                    ),
                  ),
                ],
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
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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
                                _getConnectionStatusIcon(device.connectionState),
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
                          if (device.connectionState == 'CONNECTED' && device.connectionStartTime != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Connected since: ${_formatDuration(DateTime.now().difference(device.connectionStartTime!))}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                              ),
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
          // Retry status indicator
          if (_autoReconnectActive.values.any((active) => active)) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Auto-Reconnect Status',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.orange[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._devices.where((device) => _autoReconnectActive[device.id] ?? false).map((device) {
                    final currentAttempt = _retryAttempts[device.id] ?? 0;
                    final maxAttempts = _maxRetryAttempts[device.id] ?? 3;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        children: [
                          Icon(
                            Icons.sync,
                            size: 16,
                            color: Colors.orange[700],
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${device.name}: Retrying... (${currentAttempt + 1}/$maxAttempts)',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.orange[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds the signal control section
  Widget _buildSignalControls() {
    // Gather connected devices in current order
    final connected = _devices.where((d) => d.connectionState == 'CONNECTED').toList();
    if (connected.isEmpty) return const SizedBox.shrink();

    return Column(
      children: connected.map((device) {
        final state = _deviceSignals[device.id] ?? _DeviceSignalState(deviceId: device.id);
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
                    Text('Signal Control • ${device.id}', style: Theme.of(context).textTheme.titleMedium),
                    Text(device.name, style: Theme.of(context).textTheme.bodySmall),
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
                            ? (state.isEegActive ? () => _stopEegFor(device.id) : () => _startEegFor(device.id))
                            : () => _showDisabledSignalTooltip(context, 'EEG', state.currentPreset), // Show tooltip when disabled
                          icon: Icon(state.isEegActive ? Icons.stop : Icons.play_arrow),
                          label: Text(state.isEegActive ? 'Stop EEG' : 'Start EEG'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isEegActive 
                              ? Colors.red 
                              : (state.isSignalSupported('eeg') ? Colors.green : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip('EEG', state.eegCount, state.isEegActive ? Colors.green : Colors.grey),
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
                            ? (state.isPpgActive ? () => _stopPpgFor(device.id) : () => _startPpgFor(device.id))
                            : null, // Disable button when not supported
                          icon: Icon(state.isPpgActive ? Icons.stop : Icons.play_arrow),
                          label: Text(state.isPpgActive ? 'Stop PPG' : 'Start PPG'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isPpgActive 
                              ? Colors.red 
                              : (state.isSignalSupported('ppg') ? Colors.blue : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip('PPG', state.ppgCount, state.isPpgActive ? Colors.blue : Colors.grey),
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
                            ? (state.isFnirActive ? () => _stopFnirFor(device.id) : () => _startFnirFor(device.id))
                            : () => _showDisabledSignalTooltip(context, 'FNIR (Optics)', state.currentPreset), // Show tooltip when disabled
                          icon: Icon(state.isFnirActive ? Icons.stop : Icons.play_arrow),
                          label: Text(state.isFnirActive ? 'Stop FNIR' : 'Start FNIR'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isFnirActive 
                              ? Colors.red 
                              : (state.isSignalSupported('optics') ? Colors.purple : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip('FNIR', state.fnirCount, state.isFnirActive ? Colors.purple : Colors.grey),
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
                          icon: Icon(state.isEegQualityActive ? Icons.stop : Icons.analytics),
                          label: Text(state.isEegQualityActive ? 'Stop EEG Quality' : 'Start EEG Quality'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isEegQualityActive 
                              ? Colors.red 
                              : (state.isEegActive ? Colors.teal : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip('EEG Q', state.eegQualityCount, state.isEegQualityActive ? Colors.teal : Colors.grey),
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
                          icon: Icon(state.isPpgQualityActive ? Icons.stop : Icons.analytics),
                          label: Text(state.isPpgQualityActive ? 'Stop PPG Quality' : 'Start PPG Quality'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isPpgQualityActive 
                              ? Colors.red 
                              : (state.isPpgActive ? Colors.indigo : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip('PPG Q', state.ppgQualityCount, state.isPpgQualityActive ? Colors.indigo : Colors.grey),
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
                          icon: Icon(state.isPpgQualityActive ? Icons.stop : Icons.favorite),
                          label: Text(state.isPpgQualityActive ? 'Stop Heart Quality' : 'Start Heart Quality'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isPpgQualityActive 
                              ? Colors.red 
                              : (state.isPpgActive ? Colors.pink : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip('Heart Q', state.heartQualityCount, state.isPpgQualityActive ? Colors.pink : Colors.grey),
                  ],
                ),

                const SizedBox(height: 10),

                // Artifacts row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: 'Start/Stop artifacts detection (headband, blink, jaw clench)',
                        child: ElevatedButton.icon(
                          onPressed: state.isArtifactsActive 
                            ? () => _stopArtifactsFor(device.id) 
                            : () => _startArtifactsFor(device.id),
                          icon: Icon(state.isArtifactsActive ? Icons.stop : Icons.warning),
                          label: Text(state.isArtifactsActive ? 'Stop Artifacts' : 'Start Artifacts'),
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
                    _counterChip('Artifacts', state.artifactsCount, state.isArtifactsActive ? Colors.orange : Colors.grey),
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
                          icon: Icon(state.isFnirQualityActive ? Icons.stop : Icons.analytics),
                          label: Text(state.isFnirQualityActive ? 'Stop fNIRS Quality' : 'Start fNIRS Quality'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: state.isFnirQualityActive 
                              ? Colors.red 
                              : (state.isFnirActive ? Colors.deepPurple : Colors.grey),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _counterChip('fNIRS Q', state.artifactsCount, state.isFnirQualityActive ? Colors.deepPurple : Colors.grey),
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
                        message: 'Start/Stop HSI precision measurement (headband fit quality)',
                        child: ElevatedButton.icon(
                          onPressed: state.isHsiPrecisionActive 
                            ? () => _stopHsiPrecisionFor(device.id) 
                            : () => _startHsiPrecisionFor(device.id),
                          icon: Icon(state.isHsiPrecisionActive ? Icons.stop : Icons.fit_screen),
                          label: Text(state.isHsiPrecisionActive ? 'Stop HSI Precision' : 'Start HSI Precision'),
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
                    _counterChip('HSI', state.hsiPrecisionCount, state.isHsiPrecisionActive ? Colors.amber : Colors.grey),
                  ],
                ),

                const SizedBox(height: 10),

                // Band Powers row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: 'Start/Stop band powers measurement (Alpha, Beta, Delta, Gamma, Theta)',
                        child: ElevatedButton.icon(
                          onPressed: state.isBandPowersActive 
                            ? () => _stopBandPowersFor(device.id) 
                            : () => _startBandPowersFor(device.id),
                          icon: Icon(state.isBandPowersActive ? Icons.stop : Icons.waves),
                          label: Text(state.isBandPowersActive ? 'Stop Band Powers' : 'Start Band Powers'),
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
                    _counterChip('Bands', state.bandPowersCount, state.isBandPowersActive ? Colors.lightBlue : Colors.grey),
                  ],
                ),

                const SizedBox(height: 10),

                // Other EEG-Derived row
                Row(
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: 'Start/Stop other EEG-derived measurements (notch filtered, variance)',
                        child: ElevatedButton.icon(
                          onPressed: state.isEegDerivedActive 
                            ? () => _stopEegDerivedFor(device.id) 
                            : () => _startEegDerivedFor(device.id),
                          icon: Icon(state.isEegDerivedActive ? Icons.stop : Icons.tune),
                          label: Text(state.isEegDerivedActive ? 'Stop EEG Derived' : 'Start EEG Derived'),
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
                    _counterChip('EEG D', state.eegDerivedCount, state.isEegDerivedActive ? Colors.lightBlue : Colors.grey),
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
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Text('$label: $count', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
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
    // Disable button during auto-reconnect
    if (_autoReconnectActive[device.id] ?? false) {
      return null;
    }
    
    if (device.connectionState == 'CONNECTED') {
      return () { _disconnectDevice(device); };
    } else if (device.connectionState == 'CONNECTING' ||
               device.connectionState == 'DISCONNECTING') {
      return null; // Disable button during transitions
    } else {
      return () { _connectDevice(device); };
    }
  }

  ButtonStyle _getButtonStyle(MuseDevice device) {
    // Check if auto-reconnect is active for this device
    if (_autoReconnectActive[device.id] ?? false) {
      return ElevatedButton.styleFrom(
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
      );
    }
    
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
    // Check if auto-reconnect is active for this device
    if (_autoReconnectActive[device.id] ?? false) {
      final currentAttempt = _retryAttempts[device.id] ?? 0;
      final maxAttempts = _maxRetryAttempts[device.id] ?? 3;
      return 'Retrying... (${currentAttempt + 1}/$maxAttempts)';
    }
    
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

class _DeviceSignalState {
  _DeviceSignalState({required this.deviceId});
  final String deviceId;
  bool isEegActive = false;
  bool isPpgActive = false;
  bool isFnirActive = false;
  bool dataTxEnabled = false;
  int eegCount = 0;
  int ppgCount = 0;
  int fnirCount = 0;
  StreamSubscription<Map<String, dynamic>>? eegSub;
  StreamSubscription<Map<String, dynamic>>? ppgSub;
  StreamSubscription<Map<String, dynamic>>? fnirSub;
  
  // Quality measurement state
  bool isEegQualityActive = false;
  bool isPpgQualityActive = false;
  bool isFnirQualityActive = false;
  bool isArtifactsActive = false;
  int eegQualityCount = 0;
  int ppgQualityCount = 0;
  int heartQualityCount = 0;
  int artifactsCount = 0;
  
  // New EEG-derived data state
  bool isHsiPrecisionActive = false;
  bool isBandPowersActive = false;
  bool isEegDerivedActive = false;
  int hsiPrecisionCount = 0;
  int bandPowersCount = 0;
  int eegDerivedCount = 0;
  
  // Quality measurement stream subscriptions
  StreamSubscription<Map<String, dynamic>>? eegQualitySub;
  StreamSubscription<Map<String, dynamic>>? ppgQualitySub;
  StreamSubscription<Map<String, dynamic>>? heartQualitySub;
  StreamSubscription<Map<String, dynamic>>? artifactsSub;
  
  // New EEG-derived data stream subscriptions
  StreamSubscription<Map<String, dynamic>>? hsiPrecisionSub;
  StreamSubscription<Map<String, dynamic>>? bandPowersSub;
  StreamSubscription<Map<String, dynamic>>? eegDerivedSub;
  
  // Preset management state
  List<PresetOption> availablePresets = [];
  String? currentPreset;
  bool isApplyingPreset = false;
  
  // Signal support tracking based on current preset
  bool supportsEeg = true;  // Default to true as most presets support EEG
  bool supportsPpg = false;
  bool supportsOptics = false;
  bool supportsThermistor = false;
  
  // EEG-derived data is always supported when EEG is supported
  bool get supportsEegDerived => supportsEeg;
  
  /// Update signal support based on the current preset
  void updateSignalSupport(PresetOption? preset) {
    if (preset == null) {
      // Default to basic EEG support if no preset is selected
      supportsEeg = true;
      supportsPpg = false;
      supportsOptics = false;
      supportsThermistor = false;
    } else {
      supportsEeg = preset.supportsEeg;
      supportsPpg = preset.supportsPpg;
      supportsOptics = preset.supportsOptics;
      supportsThermistor = preset.supportsThermistor;
    }
  }
  
  /// Check if a specific signal type is supported by the current preset
  bool isSignalSupported(String signalType) {
    switch (signalType.toLowerCase()) {
      case 'eeg':
        return supportsEeg;
      case 'ppg':
        return supportsPpg;
      case 'fnir':
      case 'optics':
        return supportsOptics;
      case 'thermistor':
        return supportsThermistor;
      case 'hsi_precision':
      case 'band_powers':
      case 'eeg_derived':
        return supportsEegDerived;
      default:
        return false;
    }
  }
}
