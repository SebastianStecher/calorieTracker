import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../widgets/disclaimer.dart';
import 'delete_account_screen.dart';
import 'goal_screen.dart';

/// Einstellungen: Konto-Infos, Tagesziel, Abmelden, Konto löschen (US-22 AK1).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.uid, required this.currentGoal});

  final String uid;
  final int currentGoal;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Angemeldet als'),
            subtitle: Text(auth.currentUser?.email ?? '–'),
          ),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: const Text('Tagesziel ändern'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => GoalScreen(uid: uid, currentGoal: currentGoal),
            )),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Abmelden'),
            onTap: auth.signOut,
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: error),
            title: Text('Konto löschen', style: TextStyle(color: error)),
            subtitle: const Text('Löscht das Konto und alle Einträge endgültig.'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const DeleteAccountScreen(),
            )),
          ),
          const Divider(),
          // NFR-06
          const Padding(padding: EdgeInsets.all(16), child: DisclaimerNote()),
        ],
      ),
    );
  }
}
