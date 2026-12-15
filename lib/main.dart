import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart';
import 'package:ligaduck/app/campionato/campionato_home_page.dart';
import 'package:ligaduck/app/config/models/config.dart';
import 'package:ligaduck/app/config/models/service/config_provider.dart';
import 'package:ligaduck/app/service/competizioni_provider.dart';
import 'package:ligaduck/app/service/giornate_provider.dart';
import 'package:ligaduck/app/service/partite_provider.dart';
import 'package:ligaduck/app/service/squadre_provider.dart';
import 'package:ligaduck/app/service/giocatori_provider.dart';
import 'package:ligaduck/app/service/mercato_provider.dart';
import 'package:ligaduck/app/service/nazionali_provider.dart';
import 'package:ligaduck/app/widgets/splash_page.dart';
import 'package:ligaduck/app/widgets/platform_glass.dart';
import 'package:ligaduck/services/update_notifier.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ligaduck/app/config/models/global.dart' as globals;
import 'package:ligaduck/app/service/cache_service.dart';
import 'dart:async';

// RouteObserver globale per rilevare quando si torna a una route
final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Carica le preferenze salvate all'avvio
  final prefs = await SharedPreferences.getInstance();
  globals.admin = prefs.getBool('admin') ?? false;
  globals.mostraColori = prefs.getBool('mostraColori') ?? false;
  globals.effettoNostalgia = prefs.getBool('effettoNostalgia') ?? false;
  platformGlassFallbackEnabled.value =
      prefs.getBool('platformGlassFallbackEnabled') ?? false;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SquadreProvider()),
        ChangeNotifierProvider(create: (_) => CompetizioniProvider()),
        ChangeNotifierProvider(create: (_) => ConfigProvider()),
        ChangeNotifierProvider(create: (_) => GiornateProvider()),
        ChangeNotifierProvider(create: (_) => PartiteProvider()),
        ChangeNotifierProvider(create: (_) => GiocatoriProvider()),
        ChangeNotifierProvider(create: (_) => MercatoProvider()),
        ChangeNotifierProvider(create: (_) => NazionaliProvider()),
        ChangeNotifierProvider(create: (_) => UpdateNotifier()),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Timer? _cacheCleanupTimer;
  Timer? _splashProgressTimer;
  final _cache = CacheService();

  double _splashProgress = 0.0;
  bool _loading = true;
  List<Config>? _configs;
  Object? _configError;

  @override
  void initState() {
    super.initState();
    // Pulisce la cache vecchia ogni 30 minuti
    _cacheCleanupTimer = Timer.periodic(Duration(minutes: 30), (timer) {
      _cache.cleanOldCache();
    });

    // Controlla aggiornamenti all'avvio (silenzioso)
    _checkForUpdatesOnStart();

    _loadInitialData();
  }

  void _loadInitialData() {
    // Avanza il progresso "finto" mentre attendiamo la risposta reale,
    // così l'utente vede sempre un feedback anche se il fetch è lento.
    _splashProgressTimer = Timer.periodic(const Duration(milliseconds: 480), (
      timer,
    ) {
      if (!mounted) return;
      setState(() {
        if (_splashProgress < 0.9) {
          _splashProgress += 0.12;
          if (_splashProgress > 0.9) _splashProgress = 0.9;
        }
      });
    });

    configs(context)
        .then((data) {
          _splashProgressTimer?.cancel();
          if (!mounted) return;
          setState(() {
            _splashProgress = 1.0;
            _configs = data;
          });
          Future.delayed(const Duration(milliseconds: 200), () {
            if (!mounted) return;
            setState(() => _loading = false);
          });
        })
        .catchError((e) {
          _splashProgressTimer?.cancel();
          if (!mounted) return;
          setState(() {
            _splashProgress = 1.0;
            _configError = e;
            _loading = false;
          });
        });
  }

  Future<void> _checkForUpdatesOnStart() async {
    // Attendi che l'app si carichi
    await Future.delayed(Duration(seconds: 3));

    // Controlla aggiornamenti in modo silenzioso
    try {
      final updateNotifier = Provider.of<UpdateNotifier>(
        context,
        listen: false,
      );
      await updateNotifier.checkForUpdates(silent: true);
    } catch (e) {
      // Ignora errori nel check silenzioso
      print('Errore nel check aggiornamenti all\'avvio: $e');
    }
  }

  @override
  void dispose() {
    _cacheCleanupTimer?.cancel();
    _splashProgressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: [Locale('it', 'IT')],
      locale: Locale('it', 'IT'),
      navigatorObservers: [
        routeObserver,
        if (NativeLiquidGlassUtils.supportsLiquidGlass)
          LiquidGlassNavigatorObserver(),
      ],
      home: _buildHome(),
      theme: ThemeData(fontFamily: 'Franklin Gothic'),
    );
  }

  Widget _buildHome() {
    if (_loading) {
      return SplashPage(progress: _splashProgress);
    }

    if (_configError != null) {
      return Scaffold(
        body: Center(child: Text('Errore nel caricamento dei dati')),
      );
    }

    final filteredConfigs = _configs ?? [];
    if (filteredConfigs.isEmpty) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Nessun dato disponibile'),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _splashProgress = 0.0;
                    _configError = null;
                  });
                  _loadInitialData();
                },
                child: Icon(Icons.refresh, color: Colors.blueAccent),
              ),
            ],
          ),
        ),
      );
    }

    String campionato = "";
    for (var config in filteredConfigs) {
      if (config.cod == "camp_attuale") {
        campionato = config.value;
        break;
      }
    }

    return CampionatoHomePage(
      title: "$campionato° Campionato",
      campionato: campionato,
    );
  }

  Future<List<Config>> configs(BuildContext context) async {
    return await Provider.of<ConfigProvider>(
      context,
      listen: false,
    ).fetchConfig();
  }
}
