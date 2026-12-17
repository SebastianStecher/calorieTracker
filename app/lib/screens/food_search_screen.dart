import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/food_product.dart';
import '../models/position.dart';
import '../services/food_database_service.dart';
import '../widgets/form_error.dart';
import '../widgets/macro_text.dart';

/// Lebensmittel in Open Food Facts suchen und mit Menge übernehmen (US-08).
///
/// Gibt beim Schließen die gewählte [Position] zurück (oder null bei Abbruch).
class FoodSearchScreen extends StatefulWidget {
  const FoodSearchScreen({super.key, this.initialGrams = 100});

  /// Vorbelegte Menge im Mengendialog (beim Ersetzen einer KI-Position deren Menge).
  final int initialGrams;

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final _query = TextEditingController();
  List<FoodProduct>? _results; // null = noch nicht gesucht
  bool _busy = false;
  String? _error;

  /// US-08 AK1: Suche erst ab 3 Zeichen.
  static const _minQueryLength = 3;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_busy) return;
    final query = _query.text.trim();
    if (query.length < _minQueryLength) {
      setState(() => _error = 'Bitte mindestens $_minQueryLength Zeichen eingeben.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _results = null; // alte Treffer nicht als Ergebnis der neuen Suche zeigen
    });
    try {
      final results = await context.read<FoodDatabaseService>().search(query);
      if (mounted) setState(() => _results = results);
    } on FoodDatabaseException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose(FoodProduct product) async {
    final grams = await showDialog<int>(
        context: context, builder: (_) => GramsDialog(product: product, initialGrams: widget.initialGrams));
    if (grams != null && mounted) Navigator.of(context).pop<Position>(product.toPosition(grams));
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: const Text('Lebensmittel suchen')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _query,
                    decoration: const InputDecoration(labelText: 'Lebensmittel', hintText: 'z. B. Haferflocken'),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _busy ? null : _search, child: const Text('Suchen')),
              ],
            ),
            FormError(_error),
            const SizedBox(height: 8),
            if (_busy) const LinearProgressIndicator(),
            if (results != null && results.isEmpty && !_busy)
              const Padding(padding: EdgeInsets.only(top: 24), child: Center(child: Text('Keine Treffer'))),
            if (results != null && results.isNotEmpty)
              Expanded(
                child: ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = results[i];
                    return ListTile(
                      title: Text(p.displayName),
                      subtitle: Text('${p.kcalPer100g.round()} kcal pro 100 g'), // US-08 AK2
                      onTap: () => _choose(p),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Fragt die Menge in Gramm ab und zeigt die daraus berechneten kcal (US-08 AK3).
class GramsDialog extends StatefulWidget {
  const GramsDialog({super.key, required this.product, this.initialGrams = 100});

  final FoodProduct product;
  final int initialGrams;

  @override
  State<GramsDialog> createState() => _GramsDialogState();
}

class _GramsDialogState extends State<GramsDialog> {
  // Vorbelegt und markiert: Wer sofort tippt, ersetzt den Wert
  // (sonst würde aus "80" schnell "10080").
  late final _grams = TextEditingController(text: '${widget.initialGrams}')
    ..selection = TextSelection(baseOffset: 0, extentOffset: '${widget.initialGrams}'.length);

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  int? get _value {
    final g = int.tryParse(_grams.text);
    return (g != null && g > 0 && g <= 5000) ? g : null;
  }

  @override
  Widget build(BuildContext context) {
    final g = _value;
    return AlertDialog(
      title: Text(widget.product.displayName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // US-09 AK3: kcal pro 100 g immer sichtbar, auch nach Mengenänderung.
          Text('${widget.product.kcalPer100g.round()} kcal pro 100 g'),
          TextField(
            controller: _grams,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Menge in g'),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          if (g == null)
            const Text('Bitte 1 bis 5000 g eingeben.')
          else ...[
            // US-08 AK3: kcal und Makros für die Menge berechnen.
            Text('= ${(g * widget.product.kcalPer100g / 100).round()} kcal'),
            Text(macroText(g * widget.product.proteinPer100g / 100, g * widget.product.carbsPer100g / 100,
                g * widget.product.fatPer100g / 100)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Abbrechen')),
        FilledButton(
          onPressed: g == null ? null : () => Navigator.of(context).pop<int>(g),
          child: const Text('Übernehmen'),
        ),
      ],
    );
  }
}
