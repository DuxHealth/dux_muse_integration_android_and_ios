import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muse_app/main.dart';
import 'package:muse_app/services/muse_platform_channel.dart';

void main() {
  group('Muse App Quality Controls', () {
    testWidgets('quality measurement section is displayed in signal controls', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(const MyApp());
      
      // Wait for the app to initialize
      await tester.pumpAndSettle();
      
      // Look for the quality measurement section header
      expect(find.text('Quality Measurement'), findsOneWidget);
      
      // Look for quality control buttons
      expect(find.text('Start EEG Quality'), findsOneWidget);
      expect(find.text('Start PPG Quality'), findsOneWidget);
      expect(find.text('Start Artifacts'), findsOneWidget);
      expect(find.text('Start fNIRS Quality'), findsOneWidget);
    });

    testWidgets('quality control buttons have correct icons', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(const MyApp());
      
      // Wait for the app to initialize
      await tester.pumpAndSettle();
      
      // Check that quality buttons have analytics icons
      expect(find.byIcon(Icons.analytics), findsAtLeastNWidgets(3)); // EEG, PPG, fNIRS quality
      expect(find.byIcon(Icons.warning), findsOneWidget); // Artifacts
      expect(find.byIcon(Icons.favorite), findsOneWidget); // Heart quality
    });

    testWidgets('quality counter chips are displayed', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(const MyApp());
      
      // Wait for the app to initialize
      await tester.pumpAndSettle();
      
      // Look for quality counter chips
      expect(find.text('EEG Q: 0'), findsOneWidget);
      expect(find.text('PPG Q: 0'), findsOneWidget);
      expect(find.text('Heart Q: 0'), findsOneWidget);
      expect(find.text('Artifacts: 0'), findsOneWidget);
      expect(find.text('fNIRS Q: 0'), findsOneWidget);
    });

    testWidgets('quality controls are disabled when signals are not active', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(const MyApp());
      
      // Wait for the app to initialize
      await tester.pumpAndSettle();
      
      // Initially, no signals are active, so quality controls should be disabled (grey)
      // Find the quality buttons and verify they have grey background when disabled
      final eegQualityButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Start EEG Quality'),
          matching: find.byType(ElevatedButton),
        ),
      );
      
      final ppgQualityButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Start PPG Quality'),
          matching: find.byType(ElevatedButton),
        ),
      );
      
      final fnirQualityButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Start fNIRS Quality'),
          matching: find.byType(ElevatedButton),
        ),
      );
      
      // Verify that quality controls are disabled when signals are not active
      expect(eegQualityButton.onPressed, isNull);
      expect(ppgQualityButton.onPressed, isNull);
      expect(fnirQualityButton.onPressed, isNull);
      
      // Artifacts should always be enabled since it doesn't depend on signals
      final artifactsButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Start Artifacts'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(artifactsButton.onPressed, isNotNull);
    });

    testWidgets('quality control tooltips explain disabled state', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(const MyApp());
      
      // Wait for the app to initialize
      await tester.pumpAndSettle();
      
      // Verify tooltips explain why quality controls are disabled
      expect(find.text('EEG quality measurement requires EEG signal to be active'), findsOneWidget);
      expect(find.text('PPG quality measurement requires PPG signal to be active'), findsOneWidget);
      expect(find.text('fNIRS quality measurement requires fNIRS signal to be active'), findsOneWidget);
      
      // Verify artifacts tooltip explains its purpose
      expect(find.text('Start/Stop artifacts detection (headband, blink, jaw clench)'), findsOneWidget);
    });
  });
}
