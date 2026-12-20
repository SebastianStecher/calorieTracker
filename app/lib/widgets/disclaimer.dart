import 'package:flutter/material.dart';

/// Hinweis laut NFR-06: Die App ist keine Ernährungs- oder Gesundheitsberatung.
/// Fehlte in Phase 3 (Fehler B-5, docs/testing.md).
const disclaimerText =
    'Hinweis: Diese App ist keine Ernährungs- oder Gesundheitsberatung. Die angezeigten Werte, '
    'besonders die KI-Schätzungen, können ungenau sein.';

class DisclaimerNote extends StatelessWidget {
  const DisclaimerNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            disclaimerText,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
