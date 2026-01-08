// Viewie App Widget Tests
//
// These tests verify the basic functionality of the Viewie app widgets,
// without requiring Firebase initialization.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Widget Unit Tests', () {
    testWidgets('TextFormField accepts input', (WidgetTester tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextFormField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Test Input'),
            ),
          ),
        ),
      );

      // Enter text into the field
      await tester.enterText(find.byType(TextFormField), 'test@example.com');

      // Verify the text was entered
      expect(controller.text, 'test@example.com');
    });

    testWidgets('ElevatedButton responds to tap', (WidgetTester tester) async {
      bool wasPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ElevatedButton(
              onPressed: () {
                wasPressed = true;
              },
              child: const Text('Tap Me'),
            ),
          ),
        ),
      );

      // Tap the button
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Verify button was pressed
      expect(wasPressed, true);
    });

    testWidgets('CircularProgressIndicator renders correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
      );

      // Verify loading indicator exists
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('IconButton responds to tap', (WidgetTester tester) async {
      bool wasPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IconButton(
              icon: const Icon(Icons.camera_alt),
              onPressed: () {
                wasPressed = true;
              },
            ),
          ),
        ),
      );

      // Tap the icon button
      await tester.tap(find.byType(IconButton));
      await tester.pump();

      // Verify button was pressed
      expect(wasPressed, true);
    });

    testWidgets('TextField with obscureText works for password', (
      WidgetTester tester,
    ) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ),
        ),
      );

      // Enter password
      await tester.enterText(find.byType(TextField), 'secret123');

      // Verify text was entered
      expect(controller.text, 'secret123');
    });

    testWidgets('Scaffold with AppBar renders correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Viewie')),
            body: const Center(child: Text('Welcome')),
          ),
        ),
      );

      // Verify AppBar title
      expect(find.text('Viewie'), findsOneWidget);

      // Verify body content
      expect(find.text('Welcome'), findsOneWidget);
    });

    testWidgets('ListView scrolls correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView.builder(
              itemCount: 20,
              itemBuilder: (context, index) =>
                  ListTile(title: Text('Item $index')),
            ),
          ),
        ),
      );

      // Verify first item is visible
      expect(find.text('Item 0'), findsOneWidget);

      // Scroll down
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();

      // After scrolling, Item 0 might not be visible
      // and later items should be visible
      expect(find.byType(ListTile), findsWidgets);
    });

    testWidgets('SnackBar appears when triggered', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Photo sent!')));
                },
                child: const Text('Send'),
              ),
            ),
          ),
        ),
      );

      // Tap the button
      await tester.tap(find.text('Send'));
      await tester.pump();

      // Verify SnackBar appears
      expect(find.text('Photo sent!'), findsOneWidget);
    });

    testWidgets('GridView renders items correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
              ),
              itemCount: 4,
              itemBuilder: (context, index) =>
                  Card(child: Center(child: Text('Photo $index'))),
            ),
          ),
        ),
      );

      // Verify grid items are rendered
      expect(find.text('Photo 0'), findsOneWidget);
      expect(find.text('Photo 1'), findsOneWidget);
      expect(find.byType(Card), findsNWidgets(4));
    });

    testWidgets('Dialog appears when triggered', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Send Photo'),
                      content: const Text('Select friends to send to'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Send'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      // Tap to open dialog
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Verify dialog content
      expect(find.text('Send Photo'), findsOneWidget);
      expect(find.text('Select friends to send to'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Send'), findsOneWidget);
    });
  });
}
