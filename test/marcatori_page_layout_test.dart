import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ligaduck/app/competizione/statistiche/marcatori_page.dart';
import 'package:ligaduck/app/service/models/competizione.dart';
import 'package:ligaduck/app/service/models/squadra.dart';
import 'package:ligaduck/app/service/squadre_provider.dart';
import 'package:provider/provider.dart';

class _EmptySquadreProvider extends SquadreProvider {
  @override
  Future<List<Squadra>> fetchSquadre(String campionato) async => [];
}

void main() {
  testWidgets('keeps the player sorting filter visible on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<SquadreProvider>(
        create: (_) => _EmptySquadreProvider(),
        child: MaterialApp(
          home: MarcatoriPage(
            campionato: '44',
            competizione: Competizione(
              id: 1,
              nome: 'Competizione test',
              cod: 'test',
              colori: ['#123456', '#ABCDEF'],
            ),
            marcatori: [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ordina per:'), findsOneWidget);
    expect(find.text('Quantità'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
