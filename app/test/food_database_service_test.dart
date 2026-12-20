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

  group('Überlastung von Open Food Facts (Fehler B-2)', () {
    /// Liefert nacheinander die angegebenen Statuscodes und zählt die Aufrufe.
    (FoodDatabaseService, List<Uri>) serviceWithStatuses(List<int> statuses) {
      final calls = <Uri>[];
      final service = FoodDatabaseService(
        baseUrl: 'https://off.test',
        retryDelay: Duration.zero,
        client: MockClient((request) async {
          calls.add(request.url);
          final status = statuses[calls.length - 1];
          final body = status == 200
              ? {
                  'products': [
                    {'code': '1', 'product_name': 'Haferflocken', 'nutriments': {'energy-kcal_100g': 372}},
                  ],
                }
              : {};
          return http.Response(jsonEncode(body), status);
        }),
      );
      return (service, calls);
    }

    test('503, dann 200: zweiter Versuch liefert die Treffer', () async {
      final (service, calls) = serviceWithStatuses([503, 200]);
      final results = await service.search('hafer');
      expect(results.single.name, 'Haferflocken');
      expect(calls, hasLength(2));
      expect(calls[0], calls[1]); // dieselbe Anfrage wiederholt
    });

    test('zweimal 503: verständliche Meldung statt Statuscode, nur ein Wiederholversuch', () async {
      final (service, calls) = serviceWithStatuses([503, 503, 200]);
      await expectLater(
        service.search('hafer'),
        throwsA(isA<FoodDatabaseException>().having((e) => e.message, 'message', contains('überlastet'))),
      );
      expect(calls, hasLength(2));
    });

    test('502 und 504 werden genauso behandelt, auch beim Barcode', () async {
      final (service, calls) = serviceWithStatuses([502, 504]);
      await expectLater(service.findByBarcode('3017620422003'), throwsA(isA<FoodDatabaseException>()));
      expect(calls, hasLength(2));
    });

    test('429 (Rate-Limit) wird nicht wiederholt', () async {
      final (service, calls) = serviceWithStatuses([429, 200]);
      await expectLater(service.search('hafer'), throwsA(isA<FoodDatabaseException>()));
      expect(calls, hasLength(1));
    });

    test('500 bleibt ein Fehler mit Statuscode, ohne Wiederholung', () async {
      final (service, calls) = serviceWithStatuses([500, 200]);
      await expectLater(
        service.search('hafer'),
        throwsA(isA<FoodDatabaseException>().having((e) => e.message, 'message', contains('500'))),
      );
      expect(calls, hasLength(1));
    });
  });
}
