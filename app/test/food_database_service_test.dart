import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kalorientracker/services/food_database_service.dart';

FoodDatabaseService serviceReturning(int status, Object body) => FoodDatabaseService(
      baseUrl: 'https://off.test',
      client: MockClient((_) async => http.Response(jsonEncode(body), status)),
    );

void main() {
  test('Suche liefert nur Produkte mit kcal', () async {
    final service = serviceReturning(200, {
      'products': [
        {'code': '1', 'product_name': 'Haferflocken', 'nutriments': {'energy-kcal_100g': 372}},
        {'code': '2', 'product_name': 'Ohne Werte', 'nutriments': {}},
      ],
    });
    final results = await service.search('hafer');
    expect(results.map((p) => p.name), ['Haferflocken']);
  });

  test('Barcode unbekannt (404) ergibt null statt Fehler (US-09 AK4)', () async {
    expect(await serviceReturning(404, {'status': 0}).findByBarcode('4000000000000'), isNull);
  });

  test('Rate-Limit (429) ergibt verständliche Meldung', () async {
    expect(() => serviceReturning(429, {}).search('hafer'),
        throwsA(isA<FoodDatabaseException>().having((e) => e.message, 'message', contains('Minute'))));
  });

  test('JSON-Array statt Objekt ergibt FoodDatabaseException statt Absturz', () async {
    expect(() => serviceReturning(200, []).search('hafer'), throwsA(isA<FoodDatabaseException>()));
  });
}
