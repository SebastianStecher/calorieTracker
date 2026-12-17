import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/day.dart';
import '../models/entry.dart';
import '../models/profile.dart';
import '../repositories/entry_repository.dart';
import '../services/auth_service.dart';
import 'entry_editor_screen.dart';
import 'goal_screen.dart';
import 'photo_capture_screen.dart';
import 'settings_screen.dart';

/// Tagesübersicht (US-12): Ziel, gegessene und offene kcal, Einträge von heute.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.uid, required this.profile});

  final String uid;
  final Profile profile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late String _today;
  late Stream<List<Entry>> _entries;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _subscribeToday();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  /// Abonniert die Einträge des aktuellen Tages und stellt einen Timer auf
  /// Mitternacht. Bleibt die App über Nacht offen, wechselt die Übersicht
  /// so automatisch auf den neuen Tag (Review Paket 2, Fund 2).
  void _subscribeToday() {
    final now = DateTime.now();
    _today = dateKey(now);
    _entries = context.read<EntryRepository>().watchDay(widget.uid, _today);
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnight?.cancel();
    _midnight = Timer(nextMidnight.difference(now) + const Duration(seconds: 1), () {
      if (mounted) setState(_subscribeToday);
    });
  }

  void _openEditor(EditorStart start) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EntryEditorScreen(uid: widget.uid, date: _today, start: start),
      ));

  /// Auswahl, wie die Mahlzeit erfasst werden soll.
  Future<void> _chooseCaptureMethod() async {
    final choice = await showModalBottomSheet<_Capture>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Foto analysieren'),
              subtitle: const Text('KI erkennt die Mahlzeit, du prüfst das Ergebnis'),
              onTap: () => Navigator.of(context).pop(_Capture.photo),
            ),
            ListTile(
              leading: const Icon(Icons.search),
              title: const Text('Lebensmittel suchen'),
              onTap: () => Navigator.of(context).pop(_Capture.search),
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text('Barcode scannen'),
              onTap: () => Navigator.of(context).pop(_Capture.barcode),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case _Capture.photo:
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PhotoCaptureScreen(uid: widget.uid, date: _today),
        ));
      case _Capture.search:
        _openEditor(EditorStart.search);
      case _Capture.barcode:
        _openEditor(EditorStart.barcode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.profile.dailyGoalKcal;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Heute'),
        actions: [
          IconButton(
            tooltip: 'Tagesziel ändern',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => GoalScreen(uid: widget.uid, currentGoal: goal),
            )),
          ),
          IconButton(
            tooltip: 'Einstellungen',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SettingsScreen(uid: widget.uid, currentGoal: goal),
            )),
          ),
          IconButton(
            tooltip: 'Abmelden',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _chooseCaptureMethod,
        icon: const Icon(Icons.add),
        label: const Text('Mahlzeit erfassen'),
      ),
      body: StreamBuilder<List<Entry>>(
        stream: _entries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Einträge konnten nicht geladen werden.'));
          }
          // Bilanz erst zeigen, wenn Daten da sind; sonst stünde kurz "0 gegessen".
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final entries = snapshot.data!;
          final consumed = entries.fold<int>(0, (sum, e) => sum + e.totalKcal);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              _BudgetCard(goal: goal, consumed: consumed),
              const SizedBox(height: 16),
              Text('Einträge', style: Theme.of(context).textTheme.titleMedium),
              if (entries.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('Noch keine Einträge heute.'))
              else
                for (final e in entries) _EntryTile(entry: e),
            ],
          );
        },
      ),
    );
  }
}

/// Erfassungswege auf der Startseite.
enum _Capture { photo, search, barcode }

/// Ziel, gegessen und offen (US-12 AK1).
class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.goal, required this.consumed});

  final int goal;
  final int consumed;

  @override
  Widget build(BuildContext context) {
    final open = openBudget(goal, consumed);
    final over = open < 0;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(openBudgetLabel(open),
                style: theme.textTheme.headlineSmall?.copyWith(color: over ? theme.colorScheme.error : null)),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: goal == 0 ? 0 : (consumed / goal).clamp(0, 1).toDouble()),
            const SizedBox(height: 8),
            Text('Gegessen: $consumed kcal · Tagesziel: $goal kcal'),
          ],
        ),
      ),
    );
  }
}

/// Ein Eintrag mit Uhrzeit, Lebensmitteln und kcal (US-12 AK2).
class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Text(timeOfDay(entry.createdAt)),
      title: Text(entry.positions.map((p) => p.name).join(', '), maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Text('${entry.totalKcal} kcal'),
    );
  }
}
