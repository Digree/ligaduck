import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ligaduck/app/service/models/squadra.dart';
import 'package:ligaduck/app/widgets/squadra_logo_widget.dart';
import 'package:ligaduck/services/commonService.dart';

void main() {
  test('preserves all named and custom hex colors in team logo gradients', () {
    final squadra = Squadra.fromJson({
      'id': 1,
      'nome': 'Squadra storica',
      'citta': '',
      'stadio': '',
      'cod': 'storica',
      'campionato': '34',
      'categoria': '',
      'colori': ['rosso', '#12AB34', '0xFF123456'],
    });

    expect(getSquadraColors(squadra, squadra.cod), [
      Colors.red,
      const Color(0xFF12AB34),
      const Color(0xFF123456),
    ]);
    expect(CommonService.getColor('primary', squadra), Colors.red);
    expect(
      CommonService.getColor('secondary', squadra),
      const Color(0xFF12AB34),
    );
    expect(
      CommonService.lightenColor(Colors.black, 0.5).computeLuminance(),
      closeTo(0.214, 0.001),
    );
  });

  testWidgets(
    'renders a gradient crest without an outline when no logo exists',
    (tester) async {
      final squadra = Squadra.fromJson({
        'id': 1,
        'nome': 'Squadra storica',
        'citta': '',
        'stadio': '',
        'cod': 'storica',
        'campionato': '34',
        'categoria': '',
        'colori': ['#12AB34', '#123456'],
      });
      final errorBuilder = createSquadraLogoErrorBuilder(
        codSquadra: squadra.cod,
        squadra: squadra,
        size: 50,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: errorBuilder(
                context,
                Exception('Logo not found'),
                StackTrace.current,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(ShaderMask), findsOneWidget);
      expect(find.byIcon(Icons.shield), findsOneWidget);
    },
  );
}
