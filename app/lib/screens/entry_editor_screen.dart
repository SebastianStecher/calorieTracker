import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../models/position.dart';
import '../repositories/entry_repository.dart';
import '../widgets/form_error.dart';
import '../widgets/position_tile.dart';
import '../widgets/save_error.dart';
import 'barcode_scan_screen.dart';
import 'food_search_screen.dart';

/// Womit der Prüfdialog direkt beginnt, wenn er von der Startseite geöffnet wird.
enum EditorStart { none, search, barcode }

/// Eintrag prüfen, korrigieren und speichern (US-06).
///
/// Wird leer geöffnet (manuelle Erfassung) oder mit Positionen aus der
/// KI-Analyse (ab Paket 4). Gespeichert wird erst beim Tippen auf
/// "Speichern"; "Abbrechen" verwirft alles (US-06 AK4).
class EntryEditorScreen extends StatefulWidget {
  const EntryEditorScreen({
    super.key,
    required this.uid,
    required this.date,
    this.initialPositions = const [],
    this.start = EditorStart.none,
    this.isDemo = false,
    this.remainingToday,
  });

  final String uid;

  /// Tag, unter dem gespeichert wird (JJJJ-MM-TT); kommt von der Übersicht,
  /// damit Übersicht und gespeicherter Eintrag sicher denselben Tag meinen.
  final String date;
  final List<Position> initialPositions;
  final EditorStart start;

  /// Positionen stammen aus dem Demo-Modus der KI (keine echte Analyse).
  final bool isDemo;

  /// Verbleibende KI-Analysen heute (nur nach einer Analyse bekannt).
  final int? remainingToday;

  @override
  State<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends State<EntryEditorScreen> {
  late final List<_Row> _rows = [for (final p in widget.initialPositions) _Row(p)];
  // Feste ID für diesen Eintrag: ein zweiter Speicherversuch überschreibt
  // denselben Eintrag statt einen doppelten anzulegen (Review Paket 2, Fund 1).
  late final String _entryId = context.read<EntryRepository>().newEntryId(widget.uid);
  bool _busy = false;
  String? _error;

  List<Position> get _positions => [for (final row in _rows) row.position];
  int get _totalKcal => Entry.sumKcal(_positions);
  bool get _canSave => !_busy && _rows.isNotEmpty && _rows.every((row) => row.valid);

  @override
  void initState() {
    super.initState();
    // Von der Startseite aus direkt in Suche oder Scanner springen; der
    // Prüfdialog liegt darunter und nimmt das Ergebnis auf.
    if (widget.start != EditorStart.none) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final Widget first;
        if (widget.start == EditorStart.search) {
          first = const FoodSearchScreen();
        } else {
          first = const BarcodeScanScreen();
        }
        final added = await _addFrom(first);
        // Abgebrochen, bevor etwas erfasst wurde: direkt zurück zur Startseite
        // statt in einen leeren Prüfdialog (Review Paket 3, Fund 6).
        if (!added && _rows.isEmpty && mounted) Navigator.of(context).pop();
      });
    }
  }

  /// Öffnet Suche oder Scanner und übernimmt die zurückgegebene Position.
  /// Gibt zurück, ob eine Position hinzugefügt wurde.
  Future<bool> _addFrom(Widget screen) async {
    final position = await Navigator.of(context).push<Position>(MaterialPageRoute(builder: (_) => screen));
    if (position == null || !mounted) return false;
    setState(() => _rows.add(_Row(position)));
    return true;
  }

  /// US-06 AK2: KI-Position durch ein Datenbank-Lebensmittel ersetzen.
  /// Die Menge der KI-Position ist im Mengendialog vorausgefüllt.
  Future<void> _replaceWithDatabaseFood(_Row row) async {
    final old = row.position;
    final position = await Navigator.of(
      context,
    ).push<Position>(MaterialPageRoute(builder: (_) => FoodSearchScreen(initialGrams: old.grams)));
    final index = _rows.indexOf(row);
    if (position == null || !mounted || index < 0) return;
    setState(() {
      // Menge unverändert übernommen -> sie stammt weiter aus dem Nutzertext
      // (US-04 AK4; Review Paket 4, Fund 5).
      final replacement = old.fromUserText && position.grams == old.grams
          ? position.copyWith(fromUserText: true)
          : position;
      // Neue Zeile mit neuem Schlüssel, damit das Mengenfeld den neuen Wert zeigt.
      _rows[index] = _Row(replacement);
    });
  }

  Future<void> _save() async {
    if (!_canSave) return; // US-06 AK5: kein leerer Eintrag, keine ungültige Menge
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<EntryRepository>().save(widget.uid, _entryId, date: widget.date, positions: _positions);
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (e) {
      if (mounted) setState(() => _error = saveErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasAi = _rows.any((row) => row.position.source == PositionSource.ai);
    // Während gespeichert wird, ist Abbrechen gesperrt (auch die Zurück-Taste):
    // sonst schlösse sich der Dialog, der Eintrag würde aber trotzdem
    // gespeichert – entgegen US-06 AK4 (Fehler B-7, docs/testing.md).
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mahlzeit prüfen'),
          leading: IconButton(
            tooltip: 'Abbrechen',
            icon: const Icon(Icons.close),
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasAi)
              Container(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                padding: const EdgeInsets.all(12),
                // US-03 AK2 / NFR-06: KI-Werte sind als Schätzung gekennzeichnet.
                child: Text(
                  [
                    widget.isDemo
                        ? 'Demo-Modus: Beispielwerte ohne echte KI. Bitte Mengen prüfen und korrigieren.'
                        : 'KI-Schätzung – bitte Mengen prüfen und bei Bedarf korrigieren.',
                    if (widget.remainingToday != null) 'Heute noch ${widget.remainingToday} Analysen möglich.',
                  ].join(' '),
                ),
              ),
            Expanded(
              child: _rows.isEmpty
                  ? const Center(child: Text('Noch keine Lebensmittel. Füge eines über die Suche hinzu.'))
                  : ListView.separated(
                      itemCount: _rows.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final row = _rows[i];
                        return PositionTile(
                          key: row.key,
                          position: row.position,
                          onGramsChanged: (g) => setState(() => row.position = row.position.copyWith(grams: g)),
                          onReplace: row.position.source == PositionSource.ai
                              ? () => _replaceWithDatabaseFood(row)
                              : null,
                          onValidityChanged: (valid) => setState(() => row.valid = valid),
                          onDelete: () => setState(() => _rows.remove(row)),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : () => _addFrom(const FoodSearchScreen()),
                          icon: const Icon(Icons.search),
                          label: const Text('Lebensmittel hinzufügen'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // US-09 AK1: Scanner auch im Prüfdialog erreichbar.
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _addFrom(const BarcodeScanScreen()),
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Barcode'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Summe: $_totalKcal kcal', style: Theme.of(context).textTheme.titleLarge),
                  FormError(_error),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _canSave ? _save : null, child: const Text('Speichern')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eine Zeile im Prüfdialog.
///
/// Vorher waren Positionen, Schlüssel und ungültige Zeilen drei getrennte
/// Listen, die bei jeder Änderung gemeinsam gepflegt werden mussten
/// (Refactoring mit AI, siehe docs/ai-usage.md).
class _Row {
  _Row(this.position);

  /// Stabil, solange die Zeile besteht. Die Position wird bei jeder
  /// Mengenänderung neu erzeugt; hinge der Schlüssel an ihr, verlöre das
  /// Mengenfeld beim Tippen den Fokus.
  final Key key = UniqueKey();
  Position position;

  /// false, solange das Mengenfeld ungültig ist (leer, 0, > 5000).
  bool valid = true;
}
