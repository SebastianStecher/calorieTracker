// Widget-Tests für die Ersteinrichtung des Tagesziels (US-02 AK1/AK2, NFR-06).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/models/profile.dart';
import 'package:kalorientracker/repositories/profile_repository.dart';
import 'package:kalorientracker/screens/goal_screen.dart';
import 'package:kalorientracker/widgets/disclaimer.dart';
import 'package:provider/provider.dart';

class FakeProfileRepository implements ProfileRepository {
  final saved = <(String, int)>[];

  @override
  Future<void> saveDailyGoal(String uid, int kcal) async => saved.add((uid, kcal));

  @override
  Stream<Profile?> watchProfile(String uid) => const Stream.empty();
}

Future<FakeProfileRepository> openGoalScreen(WidgetTester tester, {bool firstSetup = true}) async {
  final repo = FakeProfileRepository();
  await tester.pumpWidget(
    Provider<ProfileRepository>.value(
      value: repo,
      child: MaterialApp(home: GoalScreen(uid: 'u1', isFirstSetup: firstSetup)),
    ),
  );
  return repo;
}

Future<void> submit(WidgetTester tester, String value) async {
  await tester.enterText(find.byType(TextFormField), value);
  await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
  await tester.pump();
}

void main() {
  testWidgets('Ersteinrichtung zeigt den Hinweis "keine Ernährungsberatung" (NFR-06, Fehler B-5)', (tester) async {
    await openGoalScreen(tester);
    expect(find.text('Willkommen!'), findsOneWidget);
    expect(find.text(disclaimerText), findsOneWidget);
    expect(find.textContaining('keine Ernährungs- oder Gesundheitsberatung'), findsOneWidget);
  });

  testWidgets('Grenzwerte 799 und 6001 werden mit Hinweis abgelehnt und nicht gespeichert (US-02 AK1)', (tester) async {
    final repo = await openGoalScreen(tester);
    for (final value in ['799', '6001']) {
      await submit(tester, value);
      expect(find.text('Das Tagesziel muss zwischen 800 und 6000 kcal liegen.'), findsOneWidget, reason: value);
    }
    expect(repo.saved, isEmpty);
  });

  testWidgets('Grenzwerte 800 und 6000 werden gespeichert (US-02 AK1)', (tester) async {
    final repo = await openGoalScreen(tester);
    await submit(tester, '800');
    await submit(tester, '6000');
    expect(repo.saved, [('u1', 800), ('u1', 6000)]);
  });
}
