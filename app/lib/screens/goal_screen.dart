import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../domain/validators.dart';
import '../repositories/profile_repository.dart';
import '../widgets/disclaimer.dart';
import '../widgets/form_error.dart';
import '../widgets/save_error.dart';

/// Tagesziel festlegen oder ändern (US-02).
///
/// [isFirstSetup] = true: wird direkt nach der ersten Anmeldung gezeigt
/// (US-02 AK2), ohne Zurück-Pfeil. Sonst als eigene Seite zum Ändern.
class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key, required this.uid, this.currentGoal, this.isFirstSetup = false});

  final String uid;
  final int? currentGoal;
  final bool isFirstSetup;

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _goal =
      TextEditingController(text: widget.currentGoal?.toString() ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return; // Enter und Button nicht doppelt auslösen
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context
          .read<ProfileRepository>()
          .saveDailyGoal(widget.uid, int.parse(_goal.text.trim()));
      // Beim ersten Mal wechselt die ProfileGate von selbst zur Startseite.
      if (mounted && !widget.isFirstSetup) Navigator.of(context).pop();
    } on Exception catch (e) {
      if (mounted) setState(() => _error = saveErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isFirstSetup ? 'Willkommen!' : 'Tagesziel ändern'),
        automaticallyImplyLeading: !widget.isFirstSetup,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isFirstSetup
                        ? 'Lege zuerst dein tägliches Kalorienziel fest. Du kannst es jederzeit ändern.'
                        : 'Neues tägliches Kalorienziel:',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _goal,
                    decoration: const InputDecoration(
                      labelText: 'Tagesziel in kcal',
                      helperText: 'Zwischen $minDailyGoalKcal und $maxDailyGoalKcal kcal',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: validateDailyGoal,
                    onFieldSubmitted: (_) => _save(),
                  ),
                  FormError(_error),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: const Text('Speichern'),
                  ),
                  // NFR-06: Hinweis bei der Ersteinrichtung, also bevor die App genutzt wird.
                  if (widget.isFirstSetup) ...[const SizedBox(height: 24), const DisclaimerNote()],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
