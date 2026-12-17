import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../domain/image_check.dart';
import '../services/meal_analysis_service.dart';
import '../services/temp_file_cleanup.dart';
import '../widgets/form_error.dart';
import 'entry_editor_screen.dart';

/// Mahlzeit per Foto und optionalem Text erfassen (US-03, US-04).
///
/// Nach erfolgreicher Analyse wird dieser Bildschirm durch den Prüfdialog
/// mit den erkannten Positionen ersetzt (US-06).
class PhotoCaptureScreen extends StatefulWidget {
  const PhotoCaptureScreen({super.key, required this.uid, required this.date});

  final String uid;
  final String date;

  @override
  State<PhotoCaptureScreen> createState() => _PhotoCaptureScreenState();
}

class _PhotoCaptureScreenState extends State<PhotoCaptureScreen> {
  final _text = TextEditingController();
  Uint8List? _image;
  String _mimeType = 'image/jpeg';
  bool _busy = false;
  String? _error;

  /// Zähler, damit ein abgebrochener Aufruf sein Ergebnis nicht mehr anzeigt.
  int _request = 0;

  /// NFR-03: Bild schon bei der Aufnahme auf max. 1024 px verkleinern.
  static const _maxSide = 1024.0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final picked = await _pickImage(source);
    if (!mounted || picked == null) return; // abgebrochen oder Fehler (bereits gemeldet)
    final problem = imageProblem(picked);
    setState(() {
      _image = problem == null ? picked : null;
      _mimeType = detectImageType(picked) ?? 'image/jpeg';
      _error = problem;
    });
  }

  /// Wählt ein Bild und liest es in den Speicher.
  ///
  /// Eigene Methode mit `return` im try-Block statt einer `final`-Variable,
  /// die im try zugewiesen wird: diese Form lieferte im Web-Release-Build
  /// falsche Ergebnisse (siehe docs/implementation.md).
  Future<Uint8List?> _pickImage(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
          source: source, maxWidth: _maxSide, maxHeight: _maxSide, imageQuality: 80);
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      await deleteTempFile(file.path); // NFR-01: keine Kopie auf dem Gerät lassen
      return bytes;
    } catch (e) {
      debugPrint('Bildauswahl fehlgeschlagen: $e');
      if (mounted) setState(() => _error = 'Kamera oder Galerie nicht verfügbar.');
      return null;
    }
  }

  Future<void> _analyze() async {
    final image = _image;
    if (image == null || _busy) return;
    if (_text.text.trim().length > maxTextLength) {
      setState(() => _error = 'Die Zusatzangaben sind zu lang (max. $maxTextLength Zeichen).');
      return;
    }
    final request = ++_request;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await context
          .read<MealAnalysisService>()
          .analyze(image: image, mimeType: _mimeType, text: _text.text);
      if (!mounted || request != _request) return; // inzwischen abgebrochen
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => EntryEditorScreen(
          uid: widget.uid,
          date: widget.date,
          initialPositions: result.positions,
          isDemo: result.isDemo,
          remainingToday: result.remainingToday,
        ),
      ));
    } on MealAnalysisException catch (e) {
      if (mounted && request == _request) setState(() => _error = e.message);
    } finally {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  /// US-03 AK4: Analyse abbrechen. Der Aufruf läuft im Hintergrund weiter,
  /// sein Ergebnis wird aber verworfen. Der Server hat den Versuch schon
  /// gezählt; das wird offen gesagt (Review Paket 4, Fund 4).
  void _cancel() {
    setState(() {
      _request++;
      _busy = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Analyse abgebrochen. Der Versuch zählt zum Tageslimit.'),
    ));
  }

  /// US-03 AK3: Ausweg über die manuelle Erfassung.
  void _manual() => Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => EntryEditorScreen(uid: widget.uid, date: widget.date, start: EditorStart.search),
      ));

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Scaffold(
      appBar: AppBar(title: const Text('Foto analysieren')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(image, height: 220, fit: BoxFit.cover, semanticLabel: 'Foto der Mahlzeit'),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Kamera'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galerie'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            enabled: !_busy,
            maxLength: maxTextLength, // US-04 AK1
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Zusatzangaben (optional)',
              hintText: 'z. B. 150 g Reis gewogen, 1 EL Olivenöl',
              helperText: 'Grammangaben werden exakt übernommen.',
            ),
          ),
          FormError(_error),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: _manual,
                icon: const Icon(Icons.search),
                label: const Text('Manuell erfassen'),
              ),
            ),
          const SizedBox(height: 16),
          if (_busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text('KI analysiert die Mahlzeit … (bis zu 30 Sekunden)'),
            TextButton(onPressed: _cancel, child: const Text('Analyse abbrechen')),
          ] else
            FilledButton(
              onPressed: image == null ? null : _analyze,
              child: const Text('Analysieren'),
            ),
        ],
      ),
    );
  }
}
