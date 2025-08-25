/// Connection state machine for Muse EEG devices
/// Manages state transitions with validation and provides state history tracking
import 'connection_state.dart';

/// Represents a connection state transition
class ConnectionStateTransition {
  final ConnectionState fromState;
  final ConnectionState toState;
  final DateTime timestamp;
  final String? reason;
  final Map<String, dynamic>? metadata;

  const ConnectionStateTransition({
    required this.fromState,
    required this.toState,
    required this.timestamp,
    this.reason,
    this.metadata,
  });

  @override
  String toString() {
    return '${fromState.name} -> ${toState.name} at ${timestamp.toIso8601String()}${reason != null ? ' (${reason})' : ''}';
  }
}

/// Connection state machine with validation and transition tracking
class ConnectionStateMachine {
  ConnectionState _currentState;
  final List<ConnectionStateTransition> _transitionHistory = [];
  final Map<ConnectionState, Set<ConnectionState>> _allowedTransitions;

  ConnectionStateMachine({ConnectionState initialState = ConnectionState.disconnected})
      : _currentState = initialState,
        _allowedTransitions = {
          ConnectionState.disconnected: {
            ConnectionState.connecting,
            ConnectionState.transitioning,
          },
          ConnectionState.connecting: {
            ConnectionState.connected,
            ConnectionState.failed,
            ConnectionState.disconnected,
            ConnectionState.transitioning,
          },
          ConnectionState.connected: {
            ConnectionState.disconnected,
            ConnectionState.reconnecting,
            ConnectionState.transitioning,
          },
          ConnectionState.failed: {
            ConnectionState.disconnected,
            ConnectionState.connecting,
            ConnectionState.transitioning,
          },
          ConnectionState.reconnecting: {
            ConnectionState.connected,
            ConnectionState.failed,
            ConnectionState.disconnected,
            ConnectionState.transitioning,
          },
          ConnectionState.transitioning: {
            ConnectionState.connecting,
            ConnectionState.connected,
            ConnectionState.failed,
            ConnectionState.disconnected,
            ConnectionState.reconnecting,
          },
        };

  /// Get the current connection state
  ConnectionState get currentState => _currentState;

  /// Get the transition history
  List<ConnectionStateTransition> get transitionHistory => List.unmodifiable(_transitionHistory);

  /// Get the last transition
  ConnectionStateTransition? get lastTransition => 
      _transitionHistory.isNotEmpty ? _transitionHistory.last : null;

  /// Check if a transition is allowed
  bool canTransitionTo(ConnectionState newState) {
    return _allowedTransitions[_currentState]?.contains(newState) ?? false;
  }

  /// Attempt to transition to a new state
  /// Returns true if transition was successful, false otherwise
  bool transitionTo(
    ConnectionState newState, {
    String? reason,
    Map<String, dynamic>? metadata,
  }) {
    if (!canTransitionTo(newState)) {
      return false;
    }

    final transition = ConnectionStateTransition(
      fromState: _currentState,
      toState: newState,
      timestamp: DateTime.now(),
      reason: reason,
      metadata: metadata,
    );

    _transitionHistory.add(transition);
    _currentState = newState;

    return true;
  }

  /// Force transition to a new state (bypasses validation)
  /// Use with caution - only for error recovery scenarios
  void forceTransitionTo(
    ConnectionState newState, {
    String? reason,
    Map<String, dynamic>? metadata,
  }) {
    final transition = ConnectionStateTransition(
      fromState: _currentState,
      toState: newState,
      timestamp: DateTime.now(),
      reason: reason ?? 'Forced transition',
      metadata: metadata,
    );

    _transitionHistory.add(transition);
    _currentState = newState;
  }

  /// Reset the state machine to initial state
  void reset({ConnectionState initialState = ConnectionState.disconnected}) {
    _currentState = initialState;
    _transitionHistory.clear();
  }

  /// Get the duration of the current state
  Duration? getCurrentStateDuration() {
    if (_transitionHistory.isEmpty) return null;
    
    final lastTransition = _transitionHistory.last;
    return DateTime.now().difference(lastTransition.timestamp);
  }

  /// Get the total connection time (sum of all connected states)
  Duration getTotalConnectionTime() {
    Duration total = Duration.zero;
    DateTime? connectionStart;

    for (final transition in _transitionHistory) {
      if (transition.toState == ConnectionState.connected) {
        connectionStart = transition.timestamp;
      } else if (connectionStart != null && 
                 (transition.toState == ConnectionState.disconnected || 
                  transition.toState == ConnectionState.failed)) {
        total += transition.timestamp.difference(connectionStart);
        connectionStart = null;
      }
    }

    // Add current connection time if still connected
    if (connectionStart != null && _currentState == ConnectionState.connected) {
      total += DateTime.now().difference(connectionStart);
    }

    return total;
  }

  /// Get connection statistics
  Map<String, dynamic> getConnectionStats() {
    final totalConnections = _transitionHistory
        .where((t) => t.toState == ConnectionState.connected)
        .length;
    
    final totalFailures = _transitionHistory
        .where((t) => t.toState == ConnectionState.failed)
        .length;
    
    final totalReconnections = _transitionHistory
        .where((t) => t.toState == ConnectionState.reconnecting)
        .length;

    return {
      'totalConnections': totalConnections,
      'totalFailures': totalFailures,
      'totalReconnections': totalReconnections,
      'totalConnectionTime': getTotalConnectionTime().inSeconds,
      'currentStateDuration': getCurrentStateDuration()?.inSeconds,
      'successRate': totalConnections > 0 
          ? (totalConnections / (totalConnections + totalFailures)) * 100 
          : 0.0,
    };
  }

  /// Validate the current state is consistent
  bool validateState() {
    // Check for impossible transitions in history
    for (int i = 0; i < _transitionHistory.length - 1; i++) {
      final current = _transitionHistory[i];
      final next = _transitionHistory[i + 1];
      
      if (current.toState != next.fromState) {
        return false; // Inconsistent transition chain
      }
    }

    // Check if current state matches last transition
    if (_transitionHistory.isNotEmpty) {
      final lastTransition = _transitionHistory.last;
      if (lastTransition.toState != _currentState) {
        return false; // Current state doesn't match last transition
      }
    }

    // NEW: Check if all transitions follow allowed transition rules
    for (final transition in _transitionHistory) {
      final allowedStates = _allowedTransitions[transition.fromState];
      if (allowedStates == null || !allowedStates.contains(transition.toState)) {
        return false; // Transition violates state machine rules
      }
    }

    return true;
  }

  /// Get a summary of recent transitions
  List<ConnectionStateTransition> getRecentTransitions({int count = 5}) {
    if (_transitionHistory.length <= count) {
      return _transitionHistory;
    }
    return _transitionHistory.sublist(_transitionHistory.length - count);
  }

  /// Export state machine data for persistence
  Map<String, dynamic> toMap() {
    return {
      'currentState': _currentState.name,
      'transitionHistory': _transitionHistory.map((t) => {
        'fromState': t.fromState.name,
        'toState': t.toState.name,
        'timestamp': t.timestamp.toIso8601String(),
        'reason': t.reason,
        'metadata': t.metadata,
      }).toList(),
    };
  }

  /// Import state machine data from persistence
  void fromMap(Map<String, dynamic> map) {
    _currentState = ConnectionState.values.firstWhere(
      (e) => e.name == map['currentState'],
      orElse: () => ConnectionState.disconnected,
    );

    _transitionHistory.clear();
    final history = map['transitionHistory'] as List<dynamic>?;
    if (history != null) {
      for (final item in history) {
        final transition = ConnectionStateTransition(
          fromState: ConnectionState.values.firstWhere(
            (e) => e.name == item['fromState'],
            orElse: () => ConnectionState.disconnected,
          ),
          toState: ConnectionState.values.firstWhere(
            (e) => e.name == item['toState'],
            orElse: () => ConnectionState.disconnected,
          ),
          timestamp: DateTime.parse(item['timestamp']),
          reason: item['reason'],
          metadata: item['metadata'] != null 
              ? Map<String, dynamic>.from(item['metadata'])
              : null,
        );
        _transitionHistory.add(transition);
      }
    }
  }
}
