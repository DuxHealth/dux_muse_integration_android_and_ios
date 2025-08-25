import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/main.dart';
import 'package:muse_app/models/muse_device.dart';

void main() {
  group('Integration Tests - Complete Workflows', () {
    late TestWidgetsFlutterBinding binding;
    
    setUp(() {
      binding = TestWidgetsFlutterBinding.ensureInitialized();
    });
    
    group('SDK Initialization Workflow', () {
      testWidgets('should complete full SDK initialization workflow successfully', (WidgetTester tester) async {
        bool initializeSDKCalled = false;
        
        // Mock platform channel for successful initialization
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              initializeSDKCalled = true;
              return true; // Success
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Verify initial state
        expect(find.text('Initialize SDK'), findsOneWidget);
        expect(find.text('Not initialized'), findsOneWidget);
        expect(initializeSDKCalled, isFalse);
        
        // Perform initialization
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        
        // Verify workflow completion
        expect(initializeSDKCalled, isTrue);
        expect(find.text('SDK Initialized'), findsAtLeastNWidgets(1));
        
        // Verify scan button is now enabled (presence test)
        expect(find.text('Start Scan'), findsOneWidget);
      });
      
      testWidgets('should handle SDK initialization failure workflow', (WidgetTester tester) async {
        bool initializeSDKCalled = false;
        
        // Mock platform channel for failed initialization
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              initializeSDKCalled = true;
              return false; // Failure
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Perform initialization
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        
        // Verify failure workflow
        expect(initializeSDKCalled, isTrue);
        expect(find.text('Waiting for permissions...'), findsOneWidget);
        expect(find.text('Initialize SDK'), findsOneWidget); // Button should remain
      });
      
      testWidgets('should handle SDK initialization with platform exception', (WidgetTester tester) async {
        bool initializeSDKCalled = false;
        
        // Mock platform channel to throw exception
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              initializeSDKCalled = true;
              throw PlatformException(
                code: 'SDK_ERROR',
                message: 'Integration test error',
                details: null,
              );
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Perform initialization
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        
        // Verify exception handling workflow (platform exceptions are caught and return false)
        expect(initializeSDKCalled, isTrue);
        expect(find.text('Waiting for permissions...'), findsOneWidget);
        expect(find.text('Initialize SDK'), findsOneWidget); // Button should remain
      });
    });

    group('Device Scanning Workflow', () {
      testWidgets('should complete full device scanning workflow', (WidgetTester tester) async {
        bool initializeSDKCalled = false;
        bool startScanCalled = false;
        bool stopScanCalled = false;
        
        // Mock platform channel for scanning workflow
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            switch (methodCall.method) {
              case 'initializeSDK':
                initializeSDKCalled = true;
                return true;
              case 'startDeviceScan':
                startScanCalled = true;
                return true;
              case 'stopDeviceScan':
                stopScanCalled = true;
                return true;
              default:
                return null;
            }
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Complete SDK initialization first
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        expect(initializeSDKCalled, isTrue);
        
        // Verify scanning is available
        expect(find.text('Start Scan'), findsOneWidget);
        
        // Start scanning
        await tester.tap(find.text('Start Scan'));
        await tester.pumpAndSettle();
        expect(startScanCalled, isTrue);
        
        // Note: In a real integration test, we'd simulate scan results
        // For now, we verify the workflow can be initiated
        expect(find.text('Device Discovery'), findsOneWidget);
      });
      
      testWidgets('should prevent scanning when SDK not initialized', (WidgetTester tester) async {
        bool startScanCalled = false;
        
        // Mock platform channel
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'startDeviceScan') {
              startScanCalled = true;
              return true;
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Verify scan button exists but should be disabled
        expect(find.text('Start Scan'), findsOneWidget);
        
        // Try to start scanning without SDK initialization
        await tester.tap(find.text('Start Scan'));
        await tester.pumpAndSettle();
        
        // Verify scanning was not initiated
        expect(startScanCalled, isFalse);
      });
    });

    group('Error Recovery Workflow', () {
      testWidgets('should handle platform exception gracefully in workflow', (WidgetTester tester) async {
        // Mock platform channel to simulate various errors
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              return true; // SDK works
            }
            if (methodCall.method == 'startDeviceScan') {
              throw PlatformException(
                code: 'SCAN_ERROR',
                message: 'Scanning failed',
                details: null,
              );
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Initialize SDK successfully
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        expect(find.text('SDK Initialized'), findsAtLeastNWidgets(1));
        
        // Try to start scanning (should fail)
        await tester.tap(find.text('Start Scan'));
        await tester.pumpAndSettle();
        
        // Verify app remains functional after error
        expect(find.text('Device Discovery'), findsOneWidget);
        expect(find.text('Start Scan'), findsOneWidget);
        expect(find.byType(MyApp), findsOneWidget); // App didn't crash
      });
    });

    group('UI State Consistency', () {
      testWidgets('should maintain consistent UI state throughout workflow', (WidgetTester tester) async {
        // Mock platform channel
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              return true;
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Verify initial consistent state
        expect(find.text('Muse EEG App'), findsOneWidget);
        expect(find.text('SDK Initialization'), findsOneWidget);
        expect(find.text('Device Discovery'), findsOneWidget);
        expect(find.text('No devices found'), findsOneWidget);
        
        // Perform initialization
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        
        // Verify state consistency after initialization
        expect(find.text('Muse EEG App'), findsOneWidget); // Title remains
        expect(find.text('SDK Initialization'), findsOneWidget); // Section remains
        expect(find.text('Device Discovery'), findsOneWidget); // Section remains
        expect(find.text('No devices found'), findsOneWidget); // Empty state remains
        expect(find.text('SDK Initialized'), findsAtLeastNWidgets(1)); // Status updated
        
        // Verify structural elements remain intact
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(find.byType(Card), findsWidgets);
      });
    });

    group('Multi-Component Integration', () {
      testWidgets('should integrate LoggingService with UI operations', (WidgetTester tester) async {
        // This test verifies that logging works during UI operations
        // (We can see this in the test output with logging messages)
        
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              return true;
            }
            return null;
          },
        );
        
        // Start the app (logging should be initialized)
        await tester.pumpWidget(const MyApp());
        
        // Perform operations that should trigger logging
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        
        // Verify app functionality (logging messages should appear in test output)
        expect(find.byType(MyApp), findsOneWidget);
        expect(find.text('SDK Initialized'), findsAtLeastNWidgets(1));
      });
      
      testWidgets('should integrate MusePlatformChannel with UI correctly', (WidgetTester tester) async {
        // Verify that UI correctly uses MusePlatformChannel
        bool correctMethodCalled = false;
        String? calledMethod;
        
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            calledMethod = methodCall.method;
            if (methodCall.method == 'initializeSDK') {
              correctMethodCalled = true;
              return true;
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Trigger platform channel call
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        
        // Verify correct integration
        expect(correctMethodCalled, isTrue);
        expect(calledMethod, equals('initializeSDK'));
        expect(find.text('SDK Initialized'), findsAtLeastNWidgets(1));
      });
    });

    group('App Lifecycle Integration', () {
      testWidgets('should handle app restart gracefully', (WidgetTester tester) async {
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              return true;
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MyApp());
        
        // Initialize SDK
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        expect(find.text('SDK Initialized'), findsAtLeastNWidgets(1));
        
        // Simulate app restart by rebuilding widget tree
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        
        // Verify app structure is intact after restart (main components present)
        expect(find.text('Muse EEG App'), findsOneWidget);
        expect(find.text('SDK Initialization'), findsOneWidget);
        expect(find.text('Device Discovery'), findsOneWidget);
        expect(find.byType(MyApp), findsOneWidget); // App didn't crash
        
        // Verify the app maintains basic functionality after restart
        // Note: Button text might change based on current SDK state
      });
      
      testWidgets('should handle widget rebuilds without losing functionality', (WidgetTester tester) async {
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('muse_methods'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'initializeSDK') {
              return true;
            }
            return null;
          },
        );
        
        // Start the app
        await tester.pumpWidget(const MaterialApp(
          home: MyHomePage(title: 'Test App 1'),
        ));
        
        // Verify initial functionality
        expect(find.text('Initialize SDK'), findsOneWidget);
        
        // Rebuild with different title
        await tester.pumpWidget(const MaterialApp(
          home: MyHomePage(title: 'Test App 2'),
        ));
        await tester.pumpAndSettle();
        
        // Verify functionality is preserved
        expect(find.text('Initialize SDK'), findsOneWidget);
        expect(find.text('Device Discovery'), findsOneWidget);
        
        // Verify operations still work
        await tester.tap(find.text('Initialize SDK'));
        await tester.pumpAndSettle();
        expect(find.text('SDK Initialized'), findsAtLeastNWidgets(1));
      });
    });

    tearDown(() {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_methods'),
        null,
      );
    });
  });
}
