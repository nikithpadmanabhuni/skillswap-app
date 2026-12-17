import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillswap_campus/features/studio/studio_screen.dart';

void main() {
  testWidgets('Study Studio shows all four solo tools', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: StudioScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Study Studio'), findsOneWidget);
    expect(find.text('Focus Timer'), findsOneWidget);
    expect(find.text('Flashcards'), findsOneWidget);
    expect(find.text('Skill Roadmaps'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Daily Goals'), 200);
    expect(find.text('Daily Goals'), findsOneWidget);
  });

  testWidgets('Flashcards flip and advance', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: FlashcardsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('What is a variable?'), findsOneWidget);
    await tester.tap(find.text('What is a variable?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('named place in memory'), findsOneWidget);

    await tester.tap(find.text('I know this'));
    await tester.pumpAndSettle();
    expect(find.text('What does HTTP stand for?'), findsOneWidget);
  });

  testWidgets('Roadmap step can be ticked', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: RoadmapsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('0 of 7 days complete'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('1 of 7 days complete'), findsOneWidget);
  });
}
