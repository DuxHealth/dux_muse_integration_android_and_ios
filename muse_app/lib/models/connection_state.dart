/// Connection state management for Muse EEG devices.
/// 
/// This module defines the possible connection states for Muse EEG devices and provides
/// comprehensive utilities for state transitions, validation, and UI representation.
/// It includes extension methods for convenient state checking and display formatting.
/// 
/// The connection states follow a clear lifecycle from disconnected through connecting
/// to connected, with support for error states and reconnection scenarios.
library;

/// Represents the current connection state of a Muse device
enum ConnectionState {
  /// Device is not connected and no connection attempt is in progress
  disconnected,
  
  /// Connection attempt is currently in progress
  connecting,
  
  /// Device is successfully connected and ready for data transmission
  connected,
  
  /// Connection attempt failed and device is not connected
  failed,
  
  /// Device was connected but connection was lost, attempting to reconnect
  reconnecting,
  
  /// Device is in a transitional state (e.g., between connection states)
  transitioning
}

/// Extension methods for ConnectionState
extension ConnectionStateExtension on ConnectionState {
  /// Returns a human-readable string representation of the connection state
  String get displayName {
    switch (this) {
      case ConnectionState.disconnected:
        return 'Disconnected';
      case ConnectionState.connecting:
        return 'Connecting...';
      case ConnectionState.connected:
        return 'Connected';
      case ConnectionState.failed:
        return 'Connection Failed';
      case ConnectionState.reconnecting:
        return 'Reconnecting...';
      case ConnectionState.transitioning:
        return 'Transitioning...';
    }
  }
  
  /// Returns true if the device is currently connected or attempting to connect
  bool get isActive {
    return this == ConnectionState.connecting ||
           this == ConnectionState.connected ||
           this == ConnectionState.reconnecting;
  }
  
  /// Returns true if the device is in a stable connected state
  bool get isStable {
    return this == ConnectionState.connected;
  }
  
  /// Returns true if the device can attempt a connection
  bool get canConnect {
    return this == ConnectionState.disconnected ||
           this == ConnectionState.failed;
  }
  
  /// Returns true if the device can be disconnected
  bool get canDisconnect {
    return this == ConnectionState.connected ||
           this == ConnectionState.connecting ||
           this == ConnectionState.reconnecting;
  }
  
  /// Returns the appropriate icon name for the connection state
  String get iconName {
    switch (this) {
      case ConnectionState.disconnected:
        return 'bluetooth_disabled';
      case ConnectionState.connecting:
        return 'bluetooth_searching';
      case ConnectionState.connected:
        return 'bluetooth_connected';
      case ConnectionState.failed:
        return 'bluetooth_disabled';
      case ConnectionState.reconnecting:
        return 'bluetooth_searching';
      case ConnectionState.transitioning:
        return 'bluetooth_searching';
    }
  }
  
  /// Returns the appropriate color for the connection state
  String get colorName {
    switch (this) {
      case ConnectionState.disconnected:
        return 'grey';
      case ConnectionState.connecting:
        return 'orange';
      case ConnectionState.connected:
        return 'green';
      case ConnectionState.failed:
        return 'red';
      case ConnectionState.reconnecting:
        return 'orange';
      case ConnectionState.transitioning:
        return 'blue';
    }
  }
}
