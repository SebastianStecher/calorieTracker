import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/food_product.dart';

/// Zugriff auf Open Food Facts, direkt aus der App (ADR-003).
///
/// Kein API-Schlüssel nötig. Suchanfragen sind auf 10 pro Minute begrenzt,
/// deshalb sucht die App nur auf Knopfdruck, nicht bei jedem Tastendruck.
class FoodDatabaseService {
  FoodDatabaseService({http.Client? client, String? baseUrl, Duration retryDelay = const Duration(seconds: 1)})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.foodDatabaseUrl,
        _retryDelay = retryDelay;

  final http.Client _client;
  final String _baseUrl;

  /// Wartezeit vor dem einzigen automatischen zweiten Versuch (Fehler B-2).
  final Duration _retryDelay;

  /// Antworten, die bei Open Food Facts auf eine kurze Überlastung hindeuten.
  /// Im Systemtest lieferte die Suche sporadisch 503; der zweite Versuch
  /// klappte (Fehler B-2, docs/testing.md).
  static const _overloaded = {502, 503, 504};

  static const _timeout = Duration(seconds: 15);
  static const _fields = 'code,product_name,product_name_de,brands,nutriments';

  /// Open Food Facts bittet um einen eigenen User-Agent. Im Browser darf eine
  /// Web-App diesen Header nicht setzen, deshalb nur auf dem Handy.
  Map<String, String> get _headers =>
      kIsWeb ? const {} : const {'User-Agent': 'KI-Kalorientracker/0.1 (FH Technikum Wien Studienprojekt)'};

  /// Volltextsuche (US-08). Liefert nur Produkte mit kcal-Angabe.
  Future<List<FoodProduct>> search(String query) async {
    final uri = Uri.parse('$_baseUrl/cgi/search.pl').replace(queryParameters: {
      'search_terms': query.trim(),
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page_size': '20',
      'lc': 'de',
      'fields': _fields,
    });
    final body = await _get(uri);
    final products = body['products'];
    if (products is! List) return const [];
    return products
        .whereType<Map>()
        .map((p) => FoodProduct.fromOpenFoodFacts(Map<String, dynamic>.from(p)))
        .whereType<FoodProduct>()
        .toList();
  }

  /// Produkt per Barcode (US-09). `null`, wenn unbekannt oder ohne kcal.
  Future<FoodProduct?> findByBarcode(String barcode) async {
    final uri = Uri.parse('$_baseUrl/api/v2/product/${Uri.encodeComponent(barcode)}')
        .replace(queryParameters: {'fields': _fields});
    final body = await _get(uri, notFoundIsEmpty: true);
    final product = body['product'];
    if (body['status'] != 1 || product is! Map) return null;
    return FoodProduct.fromOpenFoodFacts({...Map<String, dynamic>.from(product), 'code': barcode});
  }

  Future<Map<String, dynamic>> _get(Uri uri, {bool notFoundIsEmpty = false}) async {
    var response = await _send(uri);
    if (_overloaded.contains(response.statusCode)) {
      // Einmal automatisch wiederholen; 429 (Rate-Limit) bewusst nicht, das
      // würde das Limit nur weiter belasten.
      await Future<void>.delayed(_retryDelay);
      response = await _send(uri);
    }
    if (response.statusCode == 404 && notFoundIsEmpty) return const {};
    if (response.statusCode == 429) {
      throw const FoodDatabaseException('Zu viele Suchanfragen. Bitte eine Minute warten.');
    }
    if (_overloaded.contains(response.statusCode)) {
      throw const FoodDatabaseException('Die Lebensmitteldatenbank ist gerade überlastet. Bitte gleich erneut versuchen.');
    }
    if (response.statusCode != 200) {
      throw FoodDatabaseException('Die Lebensmitteldatenbank meldet einen Fehler (${response.statusCode}).');
    }
    const unexpected = FoodDatabaseException('Unerwartete Antwort der Lebensmitteldatenbank.');
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw unexpected;
    }
    if (decoded is! Map) throw unexpected;
    return Map<String, dynamic>.from(decoded);
  }

  Future<http.Response> _send(Uri uri) async {
    try {
      return await _client.get(uri, headers: _headers).timeout(_timeout);
    } on TimeoutException {
      throw const FoodDatabaseException('Die Lebensmitteldatenbank antwortet nicht. Bitte später erneut versuchen.');
    } on http.ClientException {
      throw const FoodDatabaseException('Keine Verbindung zur Lebensmitteldatenbank.');
    }
  }
}

class FoodDatabaseException implements Exception {
  const FoodDatabaseException(this.message);
  final String message;

  @override
  String toString() => message;
}
