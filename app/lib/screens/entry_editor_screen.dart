import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../models/position.dart';
import '../repositories/entry_repository.dart';
import '../widgets/form_error.dart';
import '../widgets/macro_text.dart';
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
  late final List<Position> _positions = [...widget.initialPositions];
  // Stabiler Schlüssel je Zeile. Die Position selbst wird bei jeder
  // Mengenänderung neu erzeugt; hinge der Schlüssel an ihr, verlöre das
  // Eingabefeld beim Tippen den Fokus.
  late final List<Key> _keys = [for (final _ in widget.initialPositions) UniqueKey()];
  // Zeilen, deren Mengenfeld gerade ungültig ist (leer, 0, > 5000).
  final Set<Key> _invalid = {};
  // Feste ID für diesen Eintrag: ein zweiter Speicherversuch überschreibt
  // denselben Eintrag statt einen doppelten anzulegen (Review Paket 2, Fund 1).
  late final String _entryId = context.read<EntryRepository>().newEntryId(widget.uid);
  bool _busy = false;
  String? _error;

  int get _totalKcal => Entry.sumKcal(_positions);
  bool get _canSave => !_busy && _positions.isNotEmpty && _invalid.isEmpty;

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
        if (!added && _positions.isEmpty && mounted) Navigator.of(context).pop();
      });
    }
  }

  /// Öffnet Suche oder Scanner und übernimmt die zurückgegebene Position.
  /// Gibt zurück, ob eine Position hinzugefügt wurde.
  Future<bool> _addFrom(Widget screen) async {
    final position = await Navigator.of(context).push<Position>(MaterialPageRoute(builder: (_) => screen));
    if (position == null || !mounted) return false;
    setState(() {
      _positions.add(position);
      _keys.add(UniqueKey());
    });
    return true;
  }

  /// US-06 AK2: KI-Position durch ein Datenbank-Lebensmittel ersetzen.
  /// Die Menge der KI-Position ist im Mengendialog vorausgefüllt.
  Future<void> _replaceWithDatabaseFood(int index) async {
    final old = _positions[index];
    final position = await Navigator.of(context)
        .push<Position>(MaterialPageRoute(builder: (_) => FoodSearchScreen(initialGrams: old.grams)));
    if (position == null || !mounted) return;
    setState(() {
      _invalid.remove(_keys[index]);
      // Menge unverändert übernommen -> sie stammt weiter aus dem Nutzertext
      // (US-04 AK4; Review Paket 4, Fund 5).
      _positions[index] = old.fromUserText && position.grams == old.grams
          ? position.copyWith(fromUserText: true)
          : position;
      _keys[index] = UniqueKey(); // neue Zeile, damit das Mengenfeld den neuen Wert zeigt
    });
  }

  void _setGrams(int index, int grams) => setState(() => _positions[index] = _positions[index].copyWith(grams: grams));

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
    final hasAi = _positions.any((p) => p.source == PositionSource.ai);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mahlzeit prüfen'),
        leading: IconButton(
          tooltip: 'Abbrechen',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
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
              child: Text([
                widget.isDemo
                    ? 'Demo-Modus: Beispielwerte ohne echte KI. Bitte Mengen prüfen und korrigieren.'
                    : 'KI-Schätzung – bitte Mengen prüfen und bei Bedarf korrigieren.',
                if (widget.remainingToday != null) 'Heute noch ${widget.remainingToday} Analysen möglich.',
              ].join(' ')),
            ),
          Expanded(
            child: _positions.isEmpty
                ? const Center(child: Text('Noch keine Lebensmittel. Füge eines über die Suche hinzu.'))
                : ListView.separated(
                    itemCount: _positions.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) => _PositionTile(
                      key: _keys[i],
                      position: _positions[i],
                      onGramsChanged: (g) => _setGrams(i, g),
                      onReplace: _positions[i].source == PositionSource.ai ? () => _replaceWithDatabaseFood(i) : null,
                      onValidityChanged: (valid) => setState(() {
                        valid ? _invalid.remove(_keys[i]) : _invalid.add(_keys[i]);
                      }),
                      onDelete: () => setState(() {
                        _invalid.remove(_keys[i]);
                        _positions.removeAt(i);
                        _keys.removeAt(i);
                      }),
                    ),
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
                FilledButton(
                  onPressed: _canSave ? _save : null,
                  child: const Text('Speichern'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Eine Zeile im Prüfdialog: Name, Menge (änderbar), kcal, Löschen.
class _PositionTile extends StatefulWidget {
  const _PositionTile({
    super.key,
    required this.position,
    required this.onGramsChanged,
    required this.onValidityChanged,
    required this.onDelete,
    this.onReplace,
  });

  final Position position;
  final ValueChanged<int> onGramsChanged;
  final ValueChanged<bool> onValidityChanged;
  final VoidCallback onDelete;

  /// Nur bei KI-Positionen gesetzt (US-06 AK2).
  final VoidCallback? onReplace;

  @override
  State<_PositionTile> createState() => _PositionTileState();
}

class _PositionTileState extends State<_PositionTile> {
  late final TextEditingController _grams = TextEditingController(text: '${widget.position.grams}');
  bool _valid = true;

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.position;
    final tags = [
      if (p.source == PositionSource.ai) 'KI-Schätzung',
      if (p.fromUserText) 'vom Nutzer angegeben', // US-04 AK4
    ];
    return ListTile(
      title: Text(p.name),
      subtitle: Text([
        '${p.kcal.round()} kcal · ${macroText(p.protein, p.carbs, p.fat)}', // US-06 AK3
        ...tags,
      ].join('\n')),
      isThreeLine: tags.isNotEmpty,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 80,
            child: TextField(
              controller: _grams,
              decoration: InputDecoration(
                labelText: 'Menge',
                hintText: p.name,
                isDense: true,
                suffixText: 'g',
                errorText: _valid ? null : '1–5000',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              // FR-06: sofort neu berechnen. Ungültige Werte werden markiert und
              // sperren das Speichern (Review Paket 2, Fund 3).
              onChanged: (text) {
                final g = int.tryParse(text);
                final valid = g != null && g > 0 && g <= 5000;
                if (valid != _valid) {
                  setState(() => _valid = valid);
                  widget.onValidityChanged(valid);
                }
                if (valid) widget.onGramsChanged(g);
              },
            ),
          ),
          if (widget.onReplace != null)
            IconButton(
              tooltip: '${p.name} durch Datenbank-Lebensmittel ersetzen',
              icon: const Icon(Icons.swap_horiz),
              onPressed: widget.onReplace,
            ),
          IconButton(
            tooltip: '${p.name} entfernen',
            icon: const Icon(Icons.delete_outline),
            onPressed: widget.onDelete,
          ),
        ],
      ),
    );
  }
}
