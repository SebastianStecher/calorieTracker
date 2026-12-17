import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../services/auth_service.dart';
import 'goal_screen.dart';

/// Startseite nach dem Login. In Paket 2 wird daraus die Tagesübersicht (US-12).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.uid, required this.profile});

  final String uid;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Heute'),
        actions: [
          IconButton(
            tooltip: 'Tagesziel ändern',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => GoalScreen(uid: uid, currentGoal: profile.dailyGoalKcal),
            )),
          ),
          IconButton(
            tooltip: 'Abmelden',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Tagesziel: ${profile.dailyGoalKcal} kcal',
            style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}
