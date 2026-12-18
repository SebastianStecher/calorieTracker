import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/position.dart';
import 'macro_text.dart';

/// Eine Zeile im Prüfdialog (US-06): Name, kcal und Makros, Herkunft,
/// Menge (änderbar), Ersetzen (nur KI-Positionen) und Löschen.
class PositionTile extends StatefulWidget {
  const PositionTile({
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
  State<PositionTile> createState() => _PositionTileState();
}

class _PositionTileState extends State<PositionTile> {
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
      subtitle: Text(
        [
          '${p.kcal.round()} kcal · ${macroText(p.protein, p.carbs, p.fat)}', // US-06 AK3
          ...tags,
        ].join('\n'),
      ),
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
