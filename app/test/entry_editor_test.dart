// Widget-Tests für den Prüfdialog (US-06, US-03 AK2, US-04 AK4).
//
// Der Prüfdialog ist die zentrale Stelle des Kernanwendungsfalls: Hier wird
// aus der KI-Schätzung ein gespeicherter Eintrag. Firestore wird durch eine
// Attrappe ersetzt, die jeden Speicheraufruf aufzeichnet.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalorientracker/models/entry.dart';
import 'package:kalorientracker/models/position.dart';
import 'package:kalorientracker/repositories/entry_repository.dart';
import 'package:kalorientracker/screens/entry_editor_screen.dart';
import 'package:provider/provider.dart';

class SaveCall {
  SaveCall(this.uid, this.entryId, this.date, this.positions);
  final String uid;
  final String entryId;
  final String date;
  final List<Position> positions;
}

/// Ersetzt Firestore. [pending] erlaubt, einen laufenden Speichervorgang zu simulieren.
class FakeEntryRepository implements EntryRepository {
  final calls = <SaveCall>[];
  Completer<void>? pending;

  @override
  String newEntryId(String uid) => 'eintrag-1';

  @override
  Future<void> save(String uid, String entryId, {required String date, required List<Position> positions}) async {
    calls.add(SaveCall(uid, entryId, date, positions));
    await pending?.future;
  }

  @override
  Stream<List<Entry>> watchDay(String uid, String date) => const Stream.empty();
}

const reis = Position(
  name: 'Reis, gekocht',
  grams: 150,
  kcalPer100g: 130,
  proteinPer100g: 2.7,
  carbsPer100g: 28.2,
  fatPer100g: 0.3,
  source: PositionSource.ai,
  fromUserText: true,
);
const haehnchen = Position(
  name: 'Hähnchenbrust',
  grams: 120,
  kcalPer100g: 165,
  proteinPer100g: 31,
  carbsPer100g: 0,
  fatPer100g: 3.6,
  source: PositionSource.ai,
);

/// Öffnet den Prüfdialog über einer Startseite, damit "Abbrechen" etwas schließen kann.
Future<FakeEntryRepository> openEditor(WidgetTester tester, {List<Position> positions = const [reis, haehnchen]}) async {
  final repo = FakeEntryRepository();
  await tester.pumpWidget(
    Provider<EntryRepository>.value(
      value: repo,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => EntryEditorScreen(
                    uid: 'u1',
                    date: '2026-12-21',
                    initialPositions: positions,
                    isDemo: true,
                    remainingToday: 29,
                  ),
                )),
                child: const Text('Startseite'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Startseite'));
  await tester.pumpAndSettle();
  return repo;
}

Finder gramsField(String grams) =>
    find.byWidgetPredicate((w) => w is TextField && w.controller?.text == grams);
FilledButton saveButton(WidgetTester tester) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Speichern'));
IconButton cancelButton(WidgetTester tester) => tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close));

void main() {
  testWidgets('zeigt KI-Kennzeichnung, Herkunft "vom Nutzer angegeben" und Summe (US-03 AK2, US-04 AK4)', (tester) async {
    await openEditor(tester);
    expect(find.textContaining('Demo-Modus'), findsOneWidget);
    expect(find.textContaining('Heute noch 29 Analysen möglich'), findsOneWidget);
    expect(find.textContaining('KI-Schätzung'), findsNWidgets(2));
    // nur bei Reis stammt die Menge aus dem Text
    expect(find.textContaining('vom Nutzer angegeben'), findsOneWidget);
    // 150 g × 130 + 120 g × 165 = 195 + 198 = 393 kcal
    expect(find.text('Summe: 393 kcal'), findsOneWidget);
  });

  testWidgets('Mengenänderung rechnet Position und Summe sofort neu (US-06 AK3)', (tester) async {
    await openEditor(tester);
    await tester.enterText(gramsField('120'), '100');
    await tester.pump();
    // 195 + 165 = 360 kcal
    expect(find.text('Summe: 360 kcal'), findsOneWidget);
    expect(find.textContaining('165 kcal'), findsOneWidget);
  });

  testWidgets('ungültige Menge (0, leer, über 5000) sperrt Speichern (US-06 AK1/AK5)', (tester) async {
    await openEditor(tester);
    for (final invalid in ['0', '', '5001']) {
      await tester.enterText(find.byType(TextField).first, invalid);
      await tester.pump();
      expect(saveButton(tester).onPressed, isNull, reason: 'Menge "$invalid"');
      expect(find.text('1–5000'), findsOneWidget);
    }
    // Grenzwerte 1 und 5000 sind gültig
    for (final valid in ['1', '5000']) {
      await tester.enterText(find.byType(TextField).first, valid);
      await tester.pump();
      expect(saveButton(tester).onPressed, isNotNull, reason: 'Menge "$valid"');
    }
  });

  testWidgets('ohne Positionen kann nicht gespeichert werden (US-06 AK5)', (tester) async {
    final repo = await openEditor(tester);
    await tester.tap(find.byTooltip('Reis, gekocht entfernen'));
    await tester.pump();
    await tester.tap(find.byTooltip('Hähnchenbrust entfernen'));
    await tester.pump();
    expect(find.textContaining('Noch keine Lebensmittel'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pump();
    expect(repo.calls, isEmpty);
  });

  testWidgets('"Abbrechen" verwirft alles, es wird nichts gespeichert (US-06 AK4)', (tester) async {
    final repo = await openEditor(tester);
    await tester.enterText(gramsField('120'), '100');
    await tester.tap(find.byTooltip('Abbrechen'));
    await tester.pumpAndSettle();
    expect(find.text('Startseite'), findsOneWidget);
    expect(repo.calls, isEmpty);
  });

  testWidgets('"Speichern" speichert die korrigierten Positionen genau einmal und schließt (US-06 AK4)', (tester) async {
    final repo = await openEditor(tester);
    await tester.enterText(gramsField('120'), '100');
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(1));
    final call = repo.calls.single;
    expect(call.uid, 'u1');
    expect(call.entryId, 'eintrag-1');
    expect(call.date, '2026-12-21');
    expect(call.positions.map((p) => (p.name, p.grams)), [('Reis, gekocht', 150), ('Hähnchenbrust', 100)]);
    expect(call.positions.first.fromUserText, isTrue);
    expect(Entry.sumKcal(call.positions), 360);
    expect(find.text('Startseite'), findsOneWidget);
  });

  testWidgets('während des Speicherns sind Abbrechen und Zurück gesperrt (Fehler B-7)', (tester) async {
    final repo = await openEditor(tester);
    repo.pending = Completer<void>();
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pump();

    expect(cancelButton(tester).onPressed, isNull);
    expect(saveButton(tester).onPressed, isNull); // kein doppeltes Speichern
    // Zurück-Taste des Systems
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Mahlzeit prüfen'), findsOneWidget);

    repo.pending!.complete();
    await tester.pumpAndSettle();
    expect(repo.calls, hasLength(1));
    expect(find.text('Startseite'), findsOneWidget);
  });
}
