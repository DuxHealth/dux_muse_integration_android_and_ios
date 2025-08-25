import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/main.dart';

void main() {
  group('MuseEEGApp - Basic UI Tests', () {
    testWidgets('should create app with correct title', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      
      // Verify MaterialApp properties
      final MaterialApp app = tester.widget(find.byType(MaterialApp));
      expect(app.title, equals('Muse EEG App'));
      expect(app.theme?.useMaterial3, isTrue);
      
      // Verify home page is created
      expect(find.byType(MyHomePage), findsOneWidget);
      expect(find.text('Muse EEG App'), findsWidgets);
    });
    
    testWidgets('should display main home page structure', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test Muse App'),
      ));
      
      expect(find.text('Muse EEG App'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });
  });

  group('MyHomePage - Initial State', () {
    testWidgets('should display initial UI components', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Verify main UI sections are present
      expect(find.text('SDK Initialization'), findsOneWidget);
      expect(find.text('Device Discovery'), findsOneWidget);
      expect(find.text('Initialize SDK'), findsOneWidget);
      expect(find.text('Start Scan'), findsOneWidget);
      expect(find.text('Not initialized'), findsOneWidget);
      expect(find.text('Ready to scan'), findsOneWidget);
      
      // Verify initial empty device state
      expect(find.text('No devices found'), findsOneWidget);
      expect(find.text('Start scanning to discover Muse devices'), findsOneWidget);
    });
    
    testWidgets('should have proper widget structure', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Verify structural elements
      expect(find.byType(Card), findsWidgets); // Multiple cards for sections
      expect(find.byType(ElevatedButton), findsWidgets); // Multiple buttons
      expect(find.byType(Column), findsWidgets); // Layout columns
      expect(find.byType(Text), findsWidgets); // Multiple text widgets
      
      // Verify specific icons
      expect(find.byIcon(Icons.bluetooth_searching), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
    });
    
    testWidgets('should have scan button present initially', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Find the Start Scan button text
      expect(find.text('Start Scan'), findsOneWidget);
      
      // Verify the button structure exists
      expect(find.byType(ElevatedButton), findsWidgets); // Should find multiple buttons
      
      // Verify icons are present
      expect(find.byIcon(Icons.search), findsOneWidget); // Search icon for scan button
    });
  });

  group('MyHomePage - Platform Channel Integration', () {
    late TestWidgetsFlutterBinding binding;
    
    setUp(() {
      binding = TestWidgetsFlutterBinding.ensureInitialized();
    });
    
    testWidgets('should integrate with platform channel for initialization', (WidgetTester tester) async {
      bool initializeSDKCalled = false;
      
      // Mock platform channel
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_methods'),
        (MethodCall methodCall) async {
          if (methodCall.method == 'initializeSDK') {
            initializeSDKCalled = true;
            return true;
          }
          return null;
        },
      );
      
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Tap Initialize SDK button
      await tester.tap(find.text('Initialize SDK'));
      await tester.pumpAndSettle();
      
      // Verify platform channel was called
      expect(initializeSDKCalled, isTrue);
    });
    
    testWidgets('should handle platform channel setup without errors', (WidgetTester tester) async {
      // This test verifies that the widget can be created without throwing
      // when event channels are set up (even though we can't easily mock them)
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Verify widget is created successfully
      expect(find.byType(MyHomePage), findsOneWidget);
      expect(find.text('Muse EEG App'), findsOneWidget);
    });
    
    tearDown(() {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('muse_methods'),
        null,
      );
    });
  });

  group('MyHomePage - UI Responsiveness', () {
    testWidgets('should handle taps without errors', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Tap Initialize SDK button (should not crash even without platform channel response)
      await tester.tap(find.text('Initialize SDK'));
      await tester.pump(); // Just pump once to trigger the tap
      
      // Verify app is still functional
      expect(find.byType(MyHomePage), findsOneWidget);
      expect(find.text('Initialize SDK'), findsOneWidget);
    });
    
    testWidgets('should maintain accessibility features', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Verify semantic structure
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      
      // Verify buttons are accessible
      final buttons = find.byType(ElevatedButton);
      expect(buttons, findsWidgets);
      
      // Verify text is readable
      expect(find.text('Muse EEG App'), findsOneWidget);
      expect(find.text('SDK Initialization'), findsOneWidget);
    });
  });

  group('MyHomePage - Widget Composition', () {
    testWidgets('should compose UI sections correctly', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App'),
      ));
      
      // Test that all expected UI sections exist
      expect(find.text('SDK Initialization'), findsOneWidget);
      expect(find.text('Device Discovery'), findsOneWidget);
      
      // Test that buttons are in the correct state
      expect(find.text('Initialize SDK'), findsOneWidget);
      expect(find.text('Start Scan'), findsOneWidget);
      
      // Test status messages
      expect(find.text('Not initialized'), findsOneWidget);
      expect(find.text('Ready to scan'), findsOneWidget);
    });
    
    testWidgets('should handle widget rebuilds gracefully', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App 1'),
      ));
      
      expect(find.text('Muse EEG App'), findsOneWidget);
      
      // Rebuild with different title
      await tester.pumpWidget(const MaterialApp(
        home: MyHomePage(title: 'Test App 2'),
      ));
      
      // Should still work fine
      expect(find.text('Muse EEG App'), findsOneWidget);
      expect(find.text('SDK Initialization'), findsOneWidget);
    });
  });
}