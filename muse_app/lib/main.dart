/// Main entry point for the Muse EEG app.
/// Uses Flutter's MaterialApp to create a basic app with a home page that displays the status of the Muse EEG SDK.
/// Implements platform channel integration for device discovery and connection management.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Add this import
import 'services/muse_platform_channel.dart';
import 'services/logging_service.dart';
import 'models/muse_device.dart';

const EventChannel _eventChannel = EventChannel('muse_events');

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

  // Signal streaming state
  bool _isEegActive = false;
  bool _isPpgActive = false;
  bool _isFnirActive = false;
  List<Map<String, dynamic>> _eegData = [];
  List<Map<String, dynamic>> _ppgData = [];
  List<Map<String, dynamic>> _fnirData = [];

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

    // Listen to all events from the platform
    _museChannel.eventsStream.listen(
      (event) {
        _handleEvent(event);
      },
      onError: (error) {
        _handleError('Event Stream Error: $error');
      },
    );

    // Listen to signal streams
    _museChannel.eegStream.listen(
      (data) {
        setState(() {
          _eegData.add(data);
          // Keep only last 10 packets to avoid memory issues
          if (_eegData.length > 10) {
            _eegData.removeAt(0);
          }
        });
        _log.info('EEG Data: $data');
      },
      onError: (error) {
        _handleError('EEG Stream Error: $error');
      },
    );

    _museChannel.ppgStream.listen(
      (data) {
        setState(() {
          _ppgData.add(data);
          if (_ppgData.length > 10) {
            _ppgData.removeAt(0);
          }
        });
        _log.info('PPG Data: $data');
      },
      onError: (error) {
        _handleError('PPG Stream Error: $error');
      },
    );

    _museChannel.fnirStream.listen(
      (data) {
        setState(() {
          _fnirData.add(data);
          if (_fnirData.length > 10) {
            _fnirData.removeAt(0);
          }
        });
        _log.info('FNIR Data: $data');
      },
      onError: (error) {
        _handleError('FNIR Stream Error: $error');
      },
    );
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
      // Convert Map<Object?, Object?> to Map<String, dynamic> if needed
      final Map<String, dynamic> safeEvent = event is Map<String, dynamic> 
          ? event 
          : Map<String, dynamic>.fromEntries(
              event.entries.map((entry) => MapEntry(
                entry.key.toString(),
                entry.value,
              )),
            );
      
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
      });
    } catch (e) {
      _handleError('Connection status processing error: $e');
    }
  }

  /// Handle operation errors with recovery suggestions
  void _handleOperationError(Map<String, dynamic> event) {
    try {
      final data = event['data'] as Map<String, dynamic>;
      final error = data['error'] as String? ?? 'Unknown error';
      final details = data['details'] as String?;
      
      String userMessage = error;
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
  
  /// Starts EEG data streaming
  Future<void> _startEeg() async {
    _log.info('Starting EEG data stream');
    setState(() {
      _status = 'Starting EEG...';
    });

    final bool success = await _museChannel.startEeg();
    
    if (success) {
      setState(() {
        _isEegActive = true;
        _status = 'EEG streaming active';
      });
      _log.info('EEG stream started successfully');
    } else {
      setState(() {
        _status = 'Failed to start EEG stream';
      });
      _log.error('Failed to start EEG stream');
    }
  }

  /// Stops EEG data streaming
  Future<void> _stopEeg() async {
    _log.info('Stopping EEG data stream');
    setState(() {
      _status = 'Stopping EEG...';
    });

    final bool success = await _museChannel.stopEeg();
    
    if (success) {
      setState(() {
        _isEegActive = false;
        _status = 'EEG streaming stopped';
      });
      _log.info('EEG stream stopped successfully');
    } else {
      setState(() {
        _status = 'Failed to stop EEG stream';
      });
      _log.error('Failed to stop EEG stream');
    }
  }

  /// Starts PPG data streaming
  Future<void> _startPpg() async {
    _log.info('Starting PPG data stream');
    setState(() {
      _status = 'Starting PPG...';
    });

    final bool success = await _museChannel.startPpg();
    
    if (success) {
      setState(() {
        _isPpgActive = true;
        _status = 'PPG streaming active';
      });
      _log.info('PPG stream started successfully');
    } else {
      setState(() {
        _status = 'Failed to start PPG stream';
      });
      _log.error('Failed to start PPG stream');
    }
  }

  /// Stops PPG data streaming
  Future<void> _stopPpg() async {
    _log.info('Stopping PPG data stream');
    setState(() {
      _status = 'Stopping PPG...';
    });

    final bool success = await _museChannel.stopPpg();
    
    if (success) {
      setState(() {
        _isPpgActive = false;
        _status = 'PPG streaming stopped';
      });
      _log.info('PPG stream stopped successfully');
    } else {
      setState(() {
        _status = 'Failed to stop PPG stream';
      });
      _log.error('Failed to stop PPG stream');
    }
  }

  /// Starts FNIR data streaming
  Future<void> _startFnir() async {
    _log.info('Starting FNIR data stream');
    setState(() {
      _status = 'Starting FNIR...';
    });

    final bool success = await _museChannel.startFnir();
    
    if (success) {
      setState(() {
        _isFnirActive = true;
        _status = 'FNIR streaming active';
      });
      _log.info('FNIR stream started successfully');
    } else {
      setState(() {
        _status = 'Failed to start FNIR stream';
      });
      _log.error('Failed to start FNIR stream');
    }
  }

  /// Stops FNIR data streaming
  Future<void> _stopFnir() async {
    _log.info('Stopping FNIR data stream');
    setState(() {
      _status = 'Stopping FNIR...';
    });

    final bool success = await _museChannel.stopFnir();
    
    if (success) {
      setState(() {
        _isFnirActive = false;
        _status = 'FNIR streaming stopped';
      });
      _log.info('FNIR stream stopped successfully');
    } else {
      setState(() {
        _status = 'Failed to stop FNIR stream';
      });
      _log.error('Failed to stop FNIR stream');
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
                    'Attempting automatic recovery...',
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
                child: Row(
                  children: [
                    // Leading icon
                    Icon(
                      _getDeviceIcon(device.connectionState),
                      color: _getDeviceColor(device.connectionState),
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    
                    // Device info (expanded to take available space)
                    Expanded(
                      child: Column(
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
                    ),
                    
                    const SizedBox(width: 12),
                    
                    // Action button
                    SizedBox(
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
    // Only show if we have a connected device
    final hasConnectedDevice = _devices.any((device) => device.connectionState == 'CONNECTED');
    
    if (!hasConnectedDevice) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Signal Control',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            
            // EEG Controls
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isEegActive ? _stopEeg : _startEeg,
                    icon: Icon(_isEegActive ? Icons.stop : Icons.play_arrow),
                    label: Text(_isEegActive ? 'Stop EEG' : 'Start EEG'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isEegActive ? Colors.red : Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isEegActive ? Colors.green : Colors.grey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'EEG: ${_eegData.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // PPG Controls
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isPpgActive ? _stopPpg : _startPpg,
                    icon: Icon(_isPpgActive ? Icons.stop : Icons.play_arrow),
                    label: Text(_isPpgActive ? 'Stop PPG' : 'Start PPG'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isPpgActive ? Colors.red : Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isPpgActive ? Colors.blue : Colors.grey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'PPG: ${_ppgData.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // FNIR Controls
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isFnirActive ? _stopFnir : _startFnir,
                    icon: Icon(_isFnirActive ? Icons.stop : Icons.play_arrow),
                    label: Text(_isFnirActive ? 'Stop FNIR' : 'Start FNIR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isFnirActive ? Colors.red : Colors.purple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isFnirActive ? Colors.purple : Colors.grey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'FNIR: ${_fnirData.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Data Preview
            if (_eegData.isNotEmpty || _ppgData.isNotEmpty || _fnirData.isNotEmpty) ...[
              Text(
                'Recent Data',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_eegData.isNotEmpty) ...[
                      Text('EEG: ${_eegData.last['type']} - ${_eegData.last['payload']?.toString().substring(0, 50)}...'),
                      const SizedBox(height: 4),
                    ],
                    if (_ppgData.isNotEmpty) ...[
                      Text('PPG: ${_ppgData.last['type']} - ${_ppgData.last['payload']?.toString().substring(0, 50)}...'),
                      const SizedBox(height: 4),
                    ],
                    if (_fnirData.isNotEmpty) ...[
                      Text('FNIR: ${_fnirData.last['type']} - ${_fnirData.last['payload']?.toString().substring(0, 50)}...'),
                    ],
                  ],
                ),
              ),
            ],
          ],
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
      return () { _disconnectDevice(device); };
    } else if (device.connectionState == 'CONNECTING' ||
               device.connectionState == 'DISCONNECTING') {
      return null; // Disable button during transitions
    } else {
      return () { _connectDevice(device); };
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
