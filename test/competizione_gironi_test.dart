import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ligaduck/app/config/models/global.dart' as globals;
import 'package:ligaduck/app/competizione/competizione_home_page.dart';
import 'package:ligaduck/app/competizione/elimination_bracket.dart';
import 'package:ligaduck/app/service/giornate_provider.dart';
import 'package:ligaduck/app/service/models/competizione.dart';
import 'package:ligaduck/app/service/models/giornata.dart';
import 'package:ligaduck/app/service/models/nazionale.dart';
import 'package:ligaduck/app/service/models/partita.dart';
import 'package:ligaduck/app/service/models/squadra.dart';
import 'package:ligaduck/app/service/nazionali_provider.dart';
import 'package:ligaduck/app/service/partite_provider.dart';
import 'package:ligaduck/app/service/squadre_provider.dart';
import 'package:ligaduck/app/widgets/squadra_logo_widget.dart';
import 'package:ligaduck/services/update_notifier.dart';
import 'package:provider/provider.dart';

class _GiornateProvider extends GiornateProvider {
  _GiornateProvider(this.giornata);

  final Giornata giornata;

  @override
  Future<List<Giornata>> fetchGiornate(
    String campionato,
    int idCompetizione,
  ) async => [giornata];

  @override
  Future<List<PosizioneClassifica>> generaClassifica(
    String campionato,
    int idCompetizione,
    String modalita,
  ) async => [];
}

class _PartiteProvider extends PartiteProvider {
  _PartiteProvider(this.listaPartite);

  final List<Partita> listaPartite;
  final List<String> importazioni = [];
  String? importCampionato;
  String? importGiornata;
  bool importFallisce = false;
  int fetchCount = 0;

  @override
  Future<List<Partita>> fetchPartite(
    String campionato,
    String idGiornata, {
    bool forceRefresh = false,
  }) async {
    fetchCount++;
    return List.of(listaPartite);
  }

  @override
  Future<void> importaPartite(
    String campionato,
    String idGiornata,
    String jsonBody,
  ) async {
    importCampionato = campionato;
    importGiornata = idGiornata;
    importazioni.add(jsonBody);
    if (importFallisce) throw Exception('Errore backend');
  }
}

class _SquadreProvider extends SquadreProvider {
  _SquadreProvider([List<Squadra>? squadre]) : squadre = squadre ?? [];

  @override
  final List<Squadra> squadre;
  final List<Squadra> aggiornate = [];

  @override
  Future<List<Squadra>> fetchSquadre(String campionato) async => squadre;

  @override
  Future<List<Squadra>> fetchSquadreByCompetizione(
    String campionato,
    int idCompetizione,
  ) async => squadre
      .where((squadra) => squadra.competizioni.contains(idCompetizione))
      .toList();

  @override
  Future<bool> aggiornaCompetizioniSquadra(
    String campionato,
    Squadra squadra,
  ) async {
    aggiornate.add(squadra);
    final index = squadre.indexWhere((element) => element.id == squadra.id);
    if (index >= 0) squadre[index] = squadra;
    return true;
  }
}

class _NazionaliProvider extends NazionaliProvider {
  @override
  Future<List<Nazionale>> fetchNazionali(String campionato) async => [
    Nazionale.fromJson({
      'id': 'italia',
      'nome': 'Italia',
      'competizioni': [17],
    }),
  ];
}

Partita _partita(String id, int squadra, {String? nazionale}) =>
    Partita.fromJson({
      'id': id,
      'idGiornata': 'giornata',
      'idTeamHome': squadra,
      'idTeamAway': 99,
      'idNazionaleHome': nazionale,
      'teamHome': 'Casa $id',
      'teamAway': 'Ospite $id',
      'codHome': 'casa',
      'codAway': 'ospite',
      'data': '2026-01-01T12:00:00',
    });

Future<void> _apriCompetizione(
  WidgetTester tester, {
  required int id,
  required String fase,
  required List<Girone> gironi,
  required List<Partita> partite,
  String? classifica = 'Gironi',
  double larghezza = 580,
  Map<String, dynamic>? tabellone,
  _PartiteProvider? partiteProvider,
  _SquadreProvider? squadreProvider,
}) async {
  tester.view.physicalSize = Size(larghezza, 1300);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<GiornateProvider>(
          create: (_) => _GiornateProvider(
            Giornata(
              id: 'giornata',
              idCompetizione: id,
              giornata: '1',
              fase: fase,
              conclusa: false,
            ),
          ),
        ),
        ChangeNotifierProvider<PartiteProvider>(
          create: (_) => partiteProvider ?? _PartiteProvider(partite),
        ),
        ChangeNotifierProvider<SquadreProvider>(
          create: (_) => squadreProvider ?? _SquadreProvider(),
        ),
        ChangeNotifierProvider<NazionaliProvider>(
          create: (_) => _NazionaliProvider(),
        ),
        ChangeNotifierProvider(create: (_) => UpdateNotifier()),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(0.65)),
          child: child!,
        ),
        home: CompetizioneHomePage(
          title: 'Competizione',
          campionato: '44',
          competizione: Competizione(
            id: id,
            nome: 'Competizione',
            cod: 'test',
            colori: [],
            classifica: classifica,
            gironi: gironi,
            fasi: tabellone,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final gironiClub = [
    Girone(nome: 'A', idSquadre: [1, 2]),
    Girone(nome: 'B', idSquadre: [3]),
  ];
  final partiteClub = [_partita('1', 1), _partita('2', 2), _partita('3', 3)];

  testWidgets(
    'importa JSON nella giornata selezionata e permette di riprovare',
    (tester) async {
      final previousAdmin = globals.admin;
      globals.admin = true;
      addTearDown(() => globals.admin = previousAdmin);
      final provider = _PartiteProvider([])..importFallisce = true;
      await _apriCompetizione(
        tester,
        id: 10,
        fase: 'G',
        gironi: [],
        partite: [],
        classifica: null,
        partiteProvider: provider,
      );

      await tester.tap(find.widgetWithIcon(IconButton, Icons.add).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Importa partite da JSON'));
      await tester.pumpAndSettle();
      expect(find.text('Giornata: 1'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, '{');
      await tester.tap(find.text('Importa'));
      await tester.pumpAndSettle();
      expect(
        find.text('Inserisci un oggetto o un array JSON valido'),
        findsOneWidget,
      );
      expect(provider.importazioni, isEmpty);

      const body = '[{"squadra":"Città"}, {"squadra":"Roma"}]';
      await tester.enterText(find.byType(TextField).last, body);
      await tester.tap(find.text('Importa'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Errore backend'), findsOneWidget);
      expect(provider.importCampionato, '44');
      expect(provider.importGiornata, 'giornata');
      expect(provider.importazioni, [body]);

      final fetchCount = provider.fetchCount;
      provider.importFallisce = false;
      await tester.tap(find.text('Importa'));
      await tester.pumpAndSettle();
      expect(provider.importazioni, [body, body]);
      expect(provider.fetchCount, greaterThan(fetchCount));
      expect(find.text('Partite importate con successo'), findsOneWidget);
    },
  );

  testWidgets('mostra i gironi per le partite della fase a gruppi', (
    tester,
  ) async {
    await _apriCompetizione(
      tester,
      id: 16,
      fase: 'G',
      gironi: gironiClub,
      partite: partiteClub,
    );
    expect(find.text('Girone A'), findsOneWidget);
    expect(find.text('Girone B'), findsOneWidget);
  });

  testWidgets('matches historical match teams by code for fallback crests', (
    tester,
  ) async {
    final squadraStorica = Squadra.fromJson({
      'id': 42,
      'nome': 'Casa storica',
      'citta': '',
      'stadio': '',
      'cod': 'casa',
      'campionato': '44',
      'categoria': '',
      'colori': ['#123456', '#ABCDEF'],
      'competizioni': [],
    });

    await _apriCompetizione(
      tester,
      id: 16,
      fase: 'G',
      gironi: [],
      partite: [_partita('storica', 1)],
      squadreProvider: _SquadreProvider([squadraStorica]),
    );

    final logo = tester
        .widgetList<SquadraLogoWidget>(find.byType(SquadraLogoWidget))
        .firstWhere((logo) => logo.codSquadra == 'casa');
    expect(logo.squadra?.id, 42);
    expect(logo.squadra?.colori, ['#123456', '#ABCDEF']);
  });

  testWidgets('nasconde i gironi nella fase a eliminazione', (tester) async {
    await _apriCompetizione(
      tester,
      id: 16,
      fase: 'E',
      gironi: gironiClub,
      partite: partiteClub,
    );
    expect(find.text('Girone A'), findsNothing);
    expect(find.text('Girone B'), findsNothing);
    expect(find.text('Casa 1'), findsOneWidget);
  });

  testWidgets('usa i gironi configurati anche per altre competizioni', (
    tester,
  ) async {
    await _apriCompetizione(
      tester,
      id: 10,
      fase: 'G',
      gironi: gironiClub,
      partite: partiteClub,
      classifica: null,
    );
    expect(find.text('Girone A'), findsOneWidget);
    expect(find.text('Girone B'), findsOneWidget);
  });

  for (final usaIdNazionale in [true, false]) {
    testWidgets(
      'riconosce le nazionali con ${usaIdNazionale ? "ID" : "ID fittizio"}',
      (tester) async {
        await _apriCompetizione(
          tester,
          id: 17,
          fase: 'G',
          gironi: [
            Girone(nome: 'A', idNazioni: ['italia']),
          ],
          partite: [
            _partita(
              '1',
              usaIdNazionale ? 0 : 'Italia'.hashCode.abs(),
              nazionale: usaIdNazionale ? 'italia' : null,
            ),
          ],
        );
        expect(find.text('Girone A'), findsOneWidget);
      },
    );
  }

  testWidgets('non mostra etichette senza gironi configurati', (tester) async {
    await _apriCompetizione(
      tester,
      id: 16,
      fase: 'G',
      gironi: [],
      partite: partiteClub,
    );
    expect(find.text('Girone A'), findsNothing);
    expect(find.text('Casa 1'), findsOneWidget);
  });

  for (final wide in [false, true]) {
    testWidgets('competizione 16: tabellone ${wide ? "desktop" : "mobile"}', (
      tester,
    ) async {
      final tabellone = {
        'startingPhase': 'Finale',
        'rounds': [
          [
            {
              'team1': {'id': 1, 'name': 'Finalista A', 'cod': 'a'},
              'team2': {'id': 2, 'name': 'Finalista B', 'cod': 'b'},
            },
          ],
        ],
      };
      await _apriCompetizione(
        tester,
        id: 16,
        fase: 'E',
        gironi: gironiClub,
        partite: [],
        larghezza: wide ? 1600 : 580,
        tabellone: tabellone,
      );
      if (!wide) {
        await tester.tap(find.text('Eliminazione'));
        await tester.pumpAndSettle();
      }

      final bracket = tester.widget<EliminazioneBracket>(
        find.byType(EliminazioneBracket),
      );
      expect(bracket.competizioneId, 16);
      expect(bracket.tabellone, tabellone);
      expect(find.text('Finalista A'), findsOneWidget);
      expect(find.text('Finalista B'), findsOneWidget);
    });
  }

  testWidgets('cerca, abilita e disabilita squadre dalla home competizione', (
    tester,
  ) async {
    final previousAdmin = globals.admin;
    globals.admin = true;
    addTearDown(() => globals.admin = previousAdmin);
    final provider = _SquadreProvider([
      Squadra.fromJson({
        'id': 1,
        'nome': 'Squadra A',
        'cod': 'a',
        'campionato': '44',
        'citta': '',
        'stadio': '',
        'categoria': '',
        'competizioni': [10],
      }),
      Squadra.fromJson({
        'id': 2,
        'nome': 'Squadra B',
        'cod': 'b',
        'campionato': '44',
        'citta': '',
        'stadio': '',
        'categoria': '',
        'competizioni': [],
      }),
    ]);

    await _apriCompetizione(
      tester,
      id: 10,
      fase: 'G',
      gironi: [],
      partite: [],
      squadreProvider: provider,
    );
    await tester.tap(find.widgetWithText(Tab, 'Squadre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gestisci squadre'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Cerca una squadra da abilitare'),
      'Squadra B',
    );
    await tester.pumpAndSettle();
    final squadraB = find.ancestor(
      of: find.text('Squadra B'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(
        of: squadraB,
        matching: find.byIcon(Icons.add_circle_outline),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.aggiornate.last.competizioni, contains(10));

    final squadraAbilitata = find.ancestor(
      of: find.text('Squadra B'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(
        of: squadraAbilitata,
        matching: find.byIcon(Icons.remove_circle_outline),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.aggiornate.last.competizioni, isNot(contains(10)));

    await tester.tap(find.text('Disabilita tutte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disabilita tutte').last);
    await tester.pumpAndSettle();
    expect(
      provider.squadre.every((squadra) => !squadra.competizioni.contains(10)),
      isTrue,
    );
  });
}
