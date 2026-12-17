import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/account_service.dart';
import '../services/auth_service.dart';
import '../widgets/form_error.dart';

/// Konto endgültig löschen (US-22).
///
/// Ablauf (architecture.md 6.3): Passwort erneut eingeben -> frisch anmelden
/// -> Cloud Function deleteAccount löscht Daten und Konto -> abmelden.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  /// Löschen am Server ist gescheitert -> Button heißt "Erneut versuchen";
  /// ein zweiter Aufruf setzt das Löschen fort (architecture.md 6.3).
  bool _serverFailed = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Bitte das Passwort eingeben.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthService>();
    final account = context.read<AccountService>();
    try {
      await auth.reauthenticate(_password.text); // US-22 AK1
      await account.deleteAccount(); // US-22 AK2
    } on AuthFailure catch (e) {
      // Konto gibt es nicht mehr: Ein früherer Versuch hat am Server schon
      // fertig gelöscht, die App hatte nur keine Antwort mehr bekommen.
      if (e.accountGone) return _finish(auth, account);
      _fail(e.message);
      return;
    } on AccountDeletionException catch (e) {
      _fail(e.message, serverFailed: e.retryable);
      return;
    }
    await _finish(auth, account);
  }

  /// US-22 AK3: abmelden. Die AuthGate zeigt danach den Login.
  Future<void> _finish(AuthService auth, AccountService account) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await auth.signOut();
    } catch (e) {
      debugPrint('Abmelden nach dem Löschen fehlgeschlagen: $e');
      account.resetAfterSignOut();
      _fail('Konto gelöscht, Abmelden fehlgeschlagen. Bitte die App neu starten.');
      return;
    }
    account.resetAfterSignOut();
    messenger.showSnackBar(const SnackBar(content: Text('Dein Konto und alle Daten wurden gelöscht.')));
  }

  void _fail(String message, {bool serverFailed = false}) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
      _serverFailed = serverFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Konto löschen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Dein Konto, dein Tagesziel und alle Einträge werden endgültig gelöscht. '
            'Das kann nicht rückgängig gemacht werden.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            enabled: !_busy,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Passwort zur Bestätigung'),
            onSubmitted: (_) => _delete(),
          ),
          FormError(_error),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: error),
            onPressed: _busy ? null : _delete,
            child: _busy
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_serverFailed ? 'Erneut versuchen' : 'Konto endgültig löschen'),
          ),
        ],
      ),
    );
  }
}
