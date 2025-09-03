/// Centralized logging service for the Muse EEG app.
/// 
/// This service provides comprehensive logging capabilities with structured output,
/// configurable levels, and multiple output formats. It integrates with both the
/// standard dart:developer logging and a pretty-printed logger for development.
/// 
/// Features:
/// - Configurable log levels (DEBUG, INFO, WARN, ERROR)
/// - Structured logging with timestamps and context
/// - Pretty-printed output for development
/// - Platform channel call/response logging
/// - Device event and user action logging
library;

import 'dart:developer' as developer;
import 'package:logging/logging.dart';
import 'package:logger/logger.dart' as pretty_logger;

class LoggingService {
  static final LoggingService _instance = LoggingService._internal();
  factory LoggingService() => _instance;
  LoggingService._internal() {
    // Auto-initialize with default settings
    _initialize();
  }

  late final Logger _logger;
  late final pretty_logger.Logger _prettyLogger;
  bool _isInitialized = false;
  
  /// Initialize the logging service with default settings
  void _initialize() {
    if (_isInitialized) return;
    initialize(); // Call public initialize with defaults
  }
  
  /// Initialize the logging service with custom configuration.
  /// 
  /// Sets up both the standard dart:developer logger and a pretty-printed logger
  /// for development. Configures log levels and output formatting.
  /// 
  /// :param loggerName: Name identifier for the logger instance.
  /// :param level: Minimum log level to output (DEBUG, INFO, WARN, ERROR).
  void initialize({String loggerName = 'MuseApp', Level level = Level.INFO}) {
    if (_isInitialized) return; // Prevent double initialization
    
    // Set up dart:developer logging
    _logger = Logger(loggerName);
    
    // Set up pretty logger for development
    _prettyLogger = pretty_logger.Logger(
      printer: pretty_logger.PrettyPrinter(
        methodCount: 2,
        errorMethodCount: 8,
        lineLength: 120,
        colors: true,
        printEmojis: true,
        printTime: true,
      ),
    );
    
    // Configure logging level
    Logger.root.level = level;
    
    // Set up logging handler
    Logger.root.onRecord.listen((record) {
      developer.log(
        record.message,
        time: record.time,
        level: record.level.value,
        name: record.loggerName,
        error: record.error,
        stackTrace: record.stackTrace,
      );
    });
    
    _isInitialized = true;
  }
  
  /// Log debug message
  void debug(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.fine(message, error, stackTrace);
    _prettyLogger.d(message, error: error, stackTrace: stackTrace);
  }
  
  /// Log info message
  void info(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.info(message, error, stackTrace);
    _prettyLogger.i(message, error: error, stackTrace: stackTrace);
  }
  
  /// Log warning message
  void warn(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.warning(message, error, stackTrace);
    _prettyLogger.w(message, error: error, stackTrace: stackTrace);
  }
  
  /// Log error message
  void error(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.severe(message, error, stackTrace);
    _prettyLogger.e(message, error: error, stackTrace: stackTrace);
  }
  
  /// Log platform channel calls
  void platformCall(String method, [Map<String, dynamic>? parameters]) {
    info('Platform Call: $method${parameters != null ? ' with $parameters' : ''}');
  }
  
  /// Log platform channel responses
  void platformResponse(String method, dynamic result, [bool success = true]) {
    if (success) {
      info('Platform Response: $method -> $result');
    } else {
      error('Platform Error: $method -> $result');
    }
  }
  
  /// Log device events
  void deviceEvent(String eventType, Map<String, dynamic> data) {
    info('Device Event: $eventType -> $data');
  }
  
  /// Log UI actions
  void userAction(String action, [Map<String, dynamic>? context]) {
    info('User Action: $action${context != null ? ' with $context' : ''}');
  }
}
