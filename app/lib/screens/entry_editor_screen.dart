import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../models/position.dart';
import '../repositories/entry_repository.dart';
import '../widgets/form_error.dart';
import '../widgets/macro_text.dart';
import '../widgets/save_error.dart';
import 'food_search_screen.dart';

/// Eintrag prüfen, korrigieren und speichern (US-06).
///
/// Wird leer geöffnet (manuelle Erfassung) oder mit Positionen aus der
/// KI-Analyse (ab Paket 4). Gespeichert wird erst beim Tippen auf
/// "Speichern"; "Abbrechen" verwirft alles (US-06 AK4).
class EntryEditorScreen extends StatefulWidget {
  const EntryEditorScreen({super.key, required this.uid, required this.date, this.initialPositions = const []});

  final String uid;

  /// Tag, unter dem gespeichert wird (JJJJ-MM-TT); kommt von der Übersicht,
  /// damit Übersicht und gespeicherter Eintrag sicher denselben Tag meinen.
  final String date;
  final List<Position> initialPositions;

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

  Future<void> _addFromSearch() async {
    final position = await Navigator.of(context)
        .push<Position>(MaterialPageRoute(builder: (_) => const FoodSearchScreen()));
    if (position != null) {
      setState(() {
        _positions.add(position);
        _keys.add(UniqueKey());
      });
    }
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
              child: const Text('KI-Schätzung – bitte Mengen prüfen und bei Bedarf korrigieren.'),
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
                OutlinedButton.icon(
                  onPressed: _busy ? null : _addFromSearch,
                  icon: const Icon(Icons.search),
                  label: const Text('Lebensmittel hinzufügen'),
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
  });

  final Position position;
  final ValueChanged<int> onGramsChanged;
  final ValueChanged<bool> onValidityChanged;
  final VoidCallback onDelete;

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
