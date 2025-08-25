import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:muse_app/services/logging_service.dart';

void main() {
  group('LoggingService', () {
    late LoggingService loggingService;
    
    setUp(() {
      // Reset the root logger level before each test
      Logger.root.level = Level.ALL;
      // Clear any existing listeners
      Logger.root.clearListeners();
    });
    
    group('Singleton Pattern', () {
      test('should return same instance on multiple calls', () {
        final instance1 = LoggingService();
        final instance2 = LoggingService();
        
        expect(instance1, same(instance2));
      });
      
      test('should auto-initialize on first construction', () {
        final instance = LoggingService();
        
        // The service should be functional after construction
        expect(() => instance.info('Test message'), returnsNormally);
      });
    });
    
    group('Initialization', () {
      test('should initialize with default settings', () {
        loggingService = LoggingService();
        
        // Should be able to log without explicit initialization
        expect(() => loggingService.info('Test message'), returnsNormally);
        expect(() => loggingService.debug('Debug message'), returnsNormally);
        expect(() => loggingService.warn('Warning message'), returnsNormally);
        expect(() => loggingService.error('Error message'), returnsNormally);
      });
      
      test('should prevent double initialization', () {
        loggingService = LoggingService();
        
        // Multiple initializations should not throw
        expect(() => loggingService.initialize(), returnsNormally);
        expect(() => loggingService.initialize(loggerName: 'TestLogger'), returnsNormally);
      });
      
      test('should accept custom logger name and level', () {
        loggingService = LoggingService();
        
        expect(() => loggingService.initialize(
          loggerName: 'CustomLogger',
          level: Level.WARNING,
        ), returnsNormally);
      });
    });
    
    group('Log Level Methods', () {
      setUp(() {
        loggingService = LoggingService();
      });
      
      test('should log debug messages', () {
        expect(() => loggingService.debug('Debug message'), returnsNormally);
        expect(() => loggingService.debug('Debug with error', Exception('Test error')), returnsNormally);
        expect(() => loggingService.debug('Debug with stack trace', null, StackTrace.current), returnsNormally);
      });
      
      test('should log info messages', () {
        expect(() => loggingService.info('Info message'), returnsNormally);
        expect(() => loggingService.info('Info with error', Exception('Test error')), returnsNormally);
        expect(() => loggingService.info('Info with stack trace', null, StackTrace.current), returnsNormally);
      });
      
      test('should log warning messages', () {
        expect(() => loggingService.warn('Warning message'), returnsNormally);
        expect(() => loggingService.warn('Warning with error', Exception('Test error')), returnsNormally);
        expect(() => loggingService.warn('Warning with stack trace', null, StackTrace.current), returnsNormally);
      });
      
      test('should log error messages', () {
        expect(() => loggingService.error('Error message'), returnsNormally);
        expect(() => loggingService.error('Error with error', Exception('Test error')), returnsNormally);
        expect(() => loggingService.error('Error with stack trace', null, StackTrace.current), returnsNormally);
      });
    });
    
    group('Specialized Logging Methods', () {
      setUp(() {
        loggingService = LoggingService();
      });
      
      test('should log platform calls without parameters', () {
        expect(() => loggingService.platformCall('initializeSDK'), returnsNormally);
      });
      
      test('should log platform calls with parameters', () {
        final parameters = {'deviceId': 'test123', 'timeout': 5000};
        expect(() => loggingService.platformCall('connectDevice', parameters), returnsNormally);
      });
      
      test('should log successful platform responses', () {
        expect(() => loggingService.platformResponse('initializeSDK', true), returnsNormally);
        expect(() => loggingService.platformResponse('scanDevices', ['device1', 'device2']), returnsNormally);
      });
      
      test('should log failed platform responses', () {
        expect(() => loggingService.platformResponse('initializeSDK', 'Initialization failed', false), returnsNormally);
        expect(() => loggingService.platformResponse('connectDevice', 'Connection timeout', false), returnsNormally);
      });
      
      test('should log device events', () {
        final eventData = {'deviceId': 'muse123', 'connectionState': 'connected', 'batteryLevel': 85};
        expect(() => loggingService.deviceEvent('deviceDiscovered', eventData), returnsNormally);
        expect(() => loggingService.deviceEvent('connectionStatusChanged', eventData), returnsNormally);
      });
      
      test('should log user actions without context', () {
        expect(() => loggingService.userAction('Initialize SDK'), returnsNormally);
        expect(() => loggingService.userAction('Start Scan'), returnsNormally);
      });
      
      test('should log user actions with context', () {
        final context = {'screen': 'home', 'timestamp': DateTime.now().millisecondsSinceEpoch};
        expect(() => loggingService.userAction('Connect Device', context), returnsNormally);
        expect(() => loggingService.userAction('Stop Scan', context), returnsNormally);
      });
    });
    
    group('Error Handling', () {
      setUp(() {
        loggingService = LoggingService();
      });
      
      test('should handle null parameters gracefully', () {
        expect(() => loggingService.platformCall('testMethod', null), returnsNormally);
        expect(() => loggingService.userAction('testAction', null), returnsNormally);
      });
      
      test('should handle empty maps gracefully', () {
        expect(() => loggingService.platformCall('testMethod', {}), returnsNormally);
        expect(() => loggingService.deviceEvent('testEvent', {}), returnsNormally);
        expect(() => loggingService.userAction('testAction', {}), returnsNormally);
      });
      
      test('should handle complex nested data', () {
        final complexData = {
          'device': {
            'id': 'muse123',
            'specs': {
              'model': 'Muse 2',
              'firmware': '1.2.3',
              'capabilities': ['eeg', 'accelerometer', 'gyroscope']
            }
          },
          'metadata': {
            'timestamp': DateTime.now().toIso8601String(),
            'source': 'test'
          }
        };
        
        expect(() => loggingService.deviceEvent('complexEvent', complexData), returnsNormally);
        expect(() => loggingService.platformCall('complexMethod', complexData), returnsNormally);
        expect(() => loggingService.userAction('complexAction', complexData), returnsNormally);
      });
    });
  });
}
