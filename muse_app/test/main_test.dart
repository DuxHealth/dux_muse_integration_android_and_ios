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
    });

    testWidgets('quality counter chips are displayed', (WidgetTester tester) async {
      // Build the app
      await tester.pumpWidget(const MyApp());
      
      // Wait for the app to initialize
      await tester.pumpAndSettle();
      
      // Look for quality counter chips
      expect(find.text('EEG Q: 0'), findsOneWidget);
      expect(find.text('PPG Q: 0'), findsOneWidget);
      expect(find.text('Artifacts: 0'), findsOneWidget);
      expect(find.text('fNIRS Q: 0'), findsOneWidget);
    });
  });
}
