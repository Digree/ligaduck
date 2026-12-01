import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ligaduck/app/config/env.dart';
import 'package:ligaduck/app/service/cache_service.dart';
import 'package:ligaduck/app/service/models/partita.dart';
import 'package:ligaduck/app/service/partite_provider.dart';

void main() {
  for (final body in ['{"squadra":"Città"}', '[{"squadra":"Città"}]']) {
    test(
      'invia il JSON originale e invalida la cache della giornata',
      () async {
        final cache = CacheService();
        const key = 'partite_import-test_giornata';
        cache.set<List<Partita>>(key, []);
        addTearDown(() => cache.invalidate(key));

        await http.runWithClient(
          () =>
              PartiteProvider().importaPartite('import-test', 'giornata', body),
          () => MockClient((request) async {
            expect(request.method, 'POST');
            expect(
              request.url.toString(),
              '${Env.apiUrl}/import-test/import/partita/giornata',
            );
            expect(
              request.headers['content-type'],
              'application/json; charset=utf-8',
            );
            expect(utf8.decode(request.bodyBytes), body);
            return http.Response('', 201);
          }),
        );
        expect(cache.get<List<Partita>>(key), isNull);
      },
    );
  }

  test(
    'mostra errore backend e conserva la cache se importazione fallisce',
    () async {
      final cache = CacheService();
      const key = 'partite_import-test_giornata';
      cache.set<List<Partita>>(key, []);
      addTearDown(() => cache.invalidate(key));

      await expectLater(
        http.runWithClient(
          () =>
              PartiteProvider().importaPartite('import-test', 'giornata', '{}'),
          () => MockClient(
            (request) async => http.Response('JSON rifiutato', 400),
          ),
        ),
        throwsA(
          predicate<Object>(
            (error) => error.toString().contains('(400): JSON rifiutato'),
          ),
        ),
      );
      expect(cache.get<List<Partita>>(key), isNotNull);
    },
  );
}
