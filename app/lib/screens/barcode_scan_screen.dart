import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../models/food_product.dart';
import '../models/position.dart';
import '../services/food_database_service.dart';
import '../widgets/form_error.dart';
import 'food_search_screen.dart';

/// Barcode scannen und Produkt aus Open Food Facts übernehmen (US-09).
///
/// Erkennt EAN-13 und EAN-8 mit der Kamera. Zusätzlich kann der Barcode
/// eingetippt werden, z. B. am Laptop ohne Kamera oder bei schlechtem Licht.
/// Gibt beim Schließen die gewählte [Position] zurück (oder null).
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> with WidgetsBindingObserver {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8], // US-09 AK2
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _manualCode = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _notFoundCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _manualCode.dispose();
    super.dispose();
  }

  /// Kamera aus, wenn die App in den Hintergrund geht; wieder an, wenn sie
  /// zurückkommt (Review Paket 3, Fund 3).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_busy) _startCamera();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _stopCamera();
    }
  }

  // Ohne Kamera (z. B. am Laptop) werfen start/stop Fehler; die manuelle
  // Eingabe soll trotzdem funktionieren (Review Paket 3, Fund 4).
  Future<void> _startCamera() async {
    try {
      await _controller.start();
    } on MobileScannerException {
      // Hinweis zeigt bereits der errorBuilder des MobileScanner-Widgets.
    }
  }

  Future<void> _stopCamera() async {
    try {
      await _controller.stop();
    } on MobileScannerException {
      // nichts zu stoppen
    }
  }

  void _onDetect(BarcodeCapture capture) {
    final code = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (code != null) _lookup(code);
  }

  /// Schlägt [code] nach und fragt die Menge ab.
  ///
  /// Die Kamera wird sofort gestoppt, damit währenddessen kein zweiter Code
  /// erkannt wird (Review Paket 3, Fund 1). Wird danach weitergescannt,
  /// startet sie neu; das setzt auch die Sperre für zuletzt erkannte Codes
  /// zurück, sodass derselbe Code erneut gescannt werden kann (Fund 2).
  Future<void> _lookup(String code) async {
    if (_busy) return;
    final database = context.read<FoodDatabaseService>(); // vor dem ersten await holen
    setState(() {
      _busy = true;
      _error = null;
      _notFoundCode = null;
    });
    await _stopCamera();

    final (:product, :error) = await _fetch(database, code);
    if (!mounted) return;

    if (error != null || product == null) {
      // US-09 AK4: unbekannt oder ohne Nährwerte → Hinweis + manuelle Suche.
      setState(() {
        _busy = false;
        _error = error;
        if (error == null) _notFoundCode = code;
      });
      await _startCamera();
      return;
    }

    final grams = await showDialog<int>(context: context, builder: (_) => GramsDialog(product: product));
    if (!mounted) return;
    if (grams == null) {
      setState(() => _busy = false);
      await _startCamera(); // Abgebrochen: weiter scannen
      return;
    }
    Navigator.of(context).pop<Position>(product.toPosition(grams));
  }

  /// Fragt die Datenbank und liefert Produkt oder Fehlermeldung zurück.
  ///
  /// Bewusst als eigene Funktion mit Rückgabewert: Die vorherige Variante
  /// setzte eine Variable im try-Block nach einem await und las sie danach.
  /// Im optimierten Release-Build für das Web kam das Produkt dort nicht an,
  /// "nicht gefunden" erschien trotz Treffer (Fehleranalyse Paket 3).
  static Future<({FoodProduct? product, String? error})> _fetch(FoodDatabaseService database, String code) async {
    try {
      return (product: await database.findByBarcode(code), error: null);
    } on FoodDatabaseException catch (e) {
      return (product: null, error: e.message);
    }
  }

  Future<void> _openSearch() async {
    await _stopCamera();
    if (!mounted) return;
    final position = await Navigator.of(context)
        .push<Position>(MaterialPageRoute(builder: (_) => const FoodSearchScreen()));
    if (!mounted) return;
    // Ergebnis der Suche an den Prüfdialog weitergeben; ohne Ergebnis weiter scannen.
    if (position != null) {
      Navigator.of(context).pop(position);
    } else {
      await _startCamera();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Barcode scannen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                errorBuilder: (context, error) => _CameraUnavailable(error: error),
              ),
            ),
          ),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (_notFoundCode != null) ...[
            const SizedBox(height: 16),
            Text('Produkt nicht gefunden ($_notFoundCode).',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _openSearch,
              icon: const Icon(Icons.search),
              label: const Text('Stattdessen manuell suchen'),
            ),
          ],
          FormError(_error),
          const SizedBox(height: 24),
          Text('Oder Barcode eingeben:', style: Theme.of(context).textTheme.titleSmall),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualCode,
                  decoration: const InputDecoration(labelText: 'Barcode (8 oder 13 Ziffern)'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(13)],
                  onSubmitted: (_) => _lookupManual(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _busy ? null : _lookupManual, child: const Text('Nachschlagen')),
            ],
          ),
        ],
      ),
    );
  }

  void _lookupManual() {
    final code = _manualCode.text.trim();
    if (code.length != 8 && code.length != 13) {
      setState(() => _error = 'Ein Barcode hat 8 oder 13 Ziffern.');
      return;
    }
    _lookup(code);
  }
}

/// Anzeige, wenn keine Kamera verfügbar ist oder der Zugriff verweigert wurde.
class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final text = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied => 'Kein Zugriff auf die Kamera. Bitte in den Einstellungen erlauben.',
      MobileScannerErrorCode.unsupported => 'Auf diesem Gerät ist kein Kamera-Scan möglich.',
      _ => 'Die Kamera konnte nicht gestartet werden.',
    };
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(text, textAlign: TextAlign.center))),
    );
  }
}
