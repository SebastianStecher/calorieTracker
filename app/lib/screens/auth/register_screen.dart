import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/validators.dart';
import '../../services/auth_service.dart';
import '../../widgets/form_error.dart';

/// Registrierung mit E-Mail und Passwort (US-01 AK1).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordRepeat = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordRepeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return; // Enter und Button nicht doppelt auslösen
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthService>().register(_email.text, _password.text);
      // Nach der Registrierung ist man angemeldet; zurück zur AuthGate,
      // die dann die Abfrage des Tagesziels zeigt (US-02 AK2).
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrieren')),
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
                  TextFormField(
                    controller: _email,
                    decoration: const InputDecoration(labelText: 'E-Mail'),
                    keyboardType: TextInputType.emailAddress,
                    validator: validateEmail,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    decoration: const InputDecoration(
                      labelText: 'Passwort',
                      helperText: 'Mindestens $minPasswordLength Zeichen',
                    ),
                    obscureText: true,
                    validator: validatePassword,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordRepeat,
                    decoration: const InputDecoration(labelText: 'Passwort wiederholen'),
                    obscureText: true,
                    validator: (v) => v == _password.text ? null : 'Die Passwörter stimmen nicht überein.',
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  FormError(_error),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Konto anlegen'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
