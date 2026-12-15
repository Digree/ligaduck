import 'package:ligaduck/app/widgets/liquid_glass_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:ligaduck/app/widgets/liquid_glass_close_button.dart';
import 'package:ligaduck/app/competizione/competizione_home_page.dart';
import 'package:ligaduck/app/service/models/competizione.dart';
import 'package:ligaduck/app/service/models/giornata.dart';
import 'package:ligaduck/app/service/models/partita.dart';
import 'package:ligaduck/app/service/models/squadra.dart';
import 'package:ligaduck/app/service/nazionali_provider.dart';
import 'package:ligaduck/app/service/squadre_provider.dart';
import 'package:ligaduck/app/widgets/squadra_logo_widget.dart';
import 'package:ligaduck/services/commonService.dart';
import 'package:provider/provider.dart';

class MarcatoriPage extends StatefulWidget {
  final String campionato;
  final Competizione competizione;
  final List<Marcatura> marcatori;

  const MarcatoriPage({
    super.key,
    required this.campionato,
    required this.competizione,
    required this.marcatori,
  });

  @override
  State<MarcatoriPage> createState() => _MarcatoriPageState();
}

class _MarcatoriPageState extends State<MarcatoriPage> {
  late final Future<List<Squadra>> _squadreFuture;
  List<Marcatura> _displayedMarcatori = [];
  Map<int, String> _squadreMap = {};
  String _sortBy = 'Quantità';

  @override
  void initState() {
    super.initState();
    final squadreProvider = Provider.of<SquadreProvider>(
      context,
      listen: false,
    );
    _squadreFuture = squadreProvider.fetchSquadre(widget.campionato);
    _displayedMarcatori = List.from(widget.marcatori);
    _loadSquadreAndSort();
  }

  Future<void> _loadSquadreAndSort() async {
    final squadre = await _squadreFuture;
    _squadreMap = {for (var s in squadre) s.id: s.nome};
    _sortMarcatori();
  }

  void _sortMarcatori() {
    setState(() {
      if (_sortBy == 'Quantità') {
        _displayedMarcatori.sort((a, b) => b.quantita.compareTo(a.quantita));
      } else if (_sortBy == 'Nome') {
        _displayedMarcatori.sort((a, b) => a.nome.compareTo(b.nome));
      } else if (_sortBy == 'Squadra') {
        _displayedMarcatori.sort((a, b) {
          final nomeA = _squadreMap[a.idSquadra] ?? '';
          final nomeB = _squadreMap[b.idSquadra] ?? '';
          return nomeA.compareTo(nomeB);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(200),
        child: AppBar(
          automaticallyImplyLeading: false,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(
                    widget.competizione.colori.isNotEmpty
                        ? int.parse(
                            widget.competizione.colori[0].replaceFirst(
                              '#',
                              'FF',
                            ),
                            radix: 16,
                          )
                        : 0xFF000000,
                  ),
                  Color(
                    widget.competizione.colori.length > 1
                        ? int.parse(
                            widget.competizione.colori[1].replaceFirst(
                              '#',
                              'FF',
                            ),
                            radix: 16,
                          )
                        : 0xFF000000,
                  ),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: 10,
                    left: 10,
                    child: LiquidGlassBackButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CompetizioneHomePage(
                              campionato: widget.campionato,
                              competizione: widget.competizione,
                              title: widget.competizione.nome,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 16),
                        Image.asset(
                          widget.competizione.id <= 4 ||
                                  widget.competizione.id == 17 ||
                                  widget.competizione.id == 18
                              ? 'assets/logos/${widget.campionato}/logo_${widget.competizione.cod}_comp.png'
                              : 'assets/logos/logo_${widget.competizione.cod}_comp.png',
                          fit: BoxFit.contain,
                          height: 90,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.emoji_events,
                                size: 60,
                                color: Colors.white54,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Classifica Marcatori',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: widget.competizione.id == 5
                                ? 'champions'
                                : widget.competizione.id == 6 ||
                                      widget.competizione.id == 7
                                ? 'europa'
                                : widget.competizione.id == 8
                                ? 'supercup'
                                : null,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          buildHeader(context),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'Ordina per:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        fontFamily: widget.competizione.id == 5
                            ? 'champions'
                            : widget.competizione.id == 6 ||
                                  widget.competizione.id == 7
                            ? 'europa'
                            : widget.competizione.id == 8
                            ? 'supercup'
                            : null,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                SizedBox(
                  width: 160,
                  child: LiquidGlassDropdownBox(
                    child: LiquidGlassDropdownButton<String>(
                      value: _sortBy,
                      isExpanded: true,
                      items: ['Quantità', 'Nome', 'Squadra'].map((
                        String value,
                      ) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _sortBy = newValue;
                            _sortMarcatori();
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _displayedMarcatori.length,
              itemBuilder: (context, index) {
                final marcatore = _displayedMarcatori[index];
                bool isHovered = false;
                return StatefulBuilder(
                  builder: (context, setRowState) {
                    return MouseRegion(
                      onEnter: (_) => setRowState(() => isHovered = true),
                      onExit: (_) => setRowState(() => isHovered = false),
                      child: FutureBuilder<Squadra>(
                        future: getSquadra(
                          Provider.of<SquadreProvider>(context, listen: false),
                          marcatore.idSquadra ?? 0,
                          idNazionale: marcatore.idNazionale,
                        ),
                        builder: (context, snapshot) {
                          return Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isHovered
                                  ? Colors.black.withOpacity(0.05)
                                  : null,
                              border: Border(
                                bottom: BorderSide(
                                  color: Colors.grey[300]!,
                                  width: 1.0,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 70,
                                  child: Row(
                                    children: [
                                      if (snapshot.hasData)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            right: 8,
                                            left: 16,
                                          ),
                                          child: SquadraLogoWidget(
                                            codSquadra: snapshot.data!.cod,
                                            squadra: snapshot.data!,
                                            size: 30,
                                            nomeNazionale:
                                                (snapshot.data!.categoria
                                                        .toLowerCase()
                                                        .contains('naz') ||
                                                    (marcatore
                                                            .idNazionale
                                                            ?.isNotEmpty ??
                                                        false))
                                                ? snapshot.data!.nome
                                                : null,
                                          ),
                                        )
                                      else
                                        Padding(
                                          padding: EdgeInsets.only(
                                            right: 8,
                                            left: 16,
                                          ),
                                          child: SizedBox(
                                            height: 30,
                                            width: 30,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                Icon(
                                                  Icons.shield,
                                                  size: 30,
                                                  color: Colors.black,
                                                  shadows: [
                                                    Shadow(
                                                      color: Colors.black,
                                                      blurRadius: 2,
                                                    ),
                                                    Shadow(
                                                      color: Colors.black,
                                                      offset: Offset(1, 0),
                                                    ),
                                                    Shadow(
                                                      color: Colors.black,
                                                      offset: Offset(-1, 0),
                                                    ),
                                                    Shadow(
                                                      color: Colors.black,
                                                      offset: Offset(0, 1),
                                                    ),
                                                    Shadow(
                                                      color: Colors.black,
                                                      offset: Offset(0, -1),
                                                    ),
                                                  ],
                                                ),
                                                ShaderMask(
                                                  shaderCallback: (bounds) =>
                                                      LinearGradient(
                                                        colors: [
                                                          Colors.white,
                                                          Colors.grey[300]!,
                                                        ],
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                      ).createShader(bounds),
                                                  child: Icon(
                                                    Icons.shield,
                                                    size: 40,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(left: 8),
                                    child: Text(
                                      CommonService.decodePlayerName(
                                        marcatore.nome,
                                      ),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        fontFamily: widget.competizione.id == 5
                                            ? 'champions'
                                            : widget.competizione.id == 6 ||
                                                  widget.competizione.id == 7
                                            ? 'europa'
                                            : widget.competizione.id == 8
                                            ? 'supercup'
                                            : null,
                                      ),
                                      textAlign: TextAlign.left,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 50,
                                  child: Text(
                                    '${marcatore.quantita}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: widget.competizione.id == 5
                                          ? 'champions'
                                          : widget.competizione.id == 6 ||
                                                widget.competizione.id == 7
                                          ? 'europa'
                                          : widget.competizione.id == 8
                                          ? 'supercup'
                                          : null,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                SizedBox(
                                  width: 50,
                                  child: Text(
                                    '${marcatore.rig}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: widget.competizione.id == 5
                                          ? 'champions'
                                          : widget.competizione.id == 6 ||
                                                widget.competizione.id == 7
                                          ? 'europa'
                                          : widget.competizione.id == 8
                                          ? 'supercup'
                                          : null,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                SizedBox(
                                  width: 50,
                                  child: Padding(
                                    padding: EdgeInsets.only(right: 16),
                                    child: Text(
                                      '${marcatore.pun}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: widget.competizione.id == 5
                                            ? 'champions'
                                            : widget.competizione.id == 6 ||
                                                  widget.competizione.id == 7
                                            ? 'europa'
                                            : widget.competizione.id == 8
                                            ? 'supercup'
                                            : null,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildHeader(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 1,
      height: 45,
      decoration: BoxDecoration(
        color: Color(
          widget.competizione.colori.isNotEmpty
              ? int.parse(
                  widget.competizione.colori[0].replaceFirst('#', 'FF'),
                  radix: 16,
                )
              : 0xFF000000,
        ),
        border: Border(
          bottom: BorderSide(
            color: Colors.grey[350] ?? Colors.grey,
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Padding(
              padding: EdgeInsets.only(left: 16),
              child: Text(
                'Squadra',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontFamily: widget.competizione.id == 5
                      ? 'champions'
                      : widget.competizione.id == 6 ||
                            widget.competizione.id == 7
                      ? 'europa'
                      : widget.competizione.id == 8
                      ? 'supercup'
                      : null,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: 8),
              child: Text(
                'Giocatore',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontFamily: widget.competizione.id == 5
                      ? 'champions'
                      : widget.competizione.id == 6 ||
                            widget.competizione.id == 7
                      ? 'europa'
                      : widget.competizione.id == 8
                      ? 'supercup'
                      : null,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 50,
            child: Text(
              'Gol',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontFamily: widget.competizione.id == 5
                    ? 'champions'
                    : widget.competizione.id == 6 || widget.competizione.id == 7
                    ? 'europa'
                    : widget.competizione.id == 8
                    ? 'supercup'
                    : null,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: 50,
            child: Text(
              'Rig',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontFamily: widget.competizione.id == 5
                    ? 'champions'
                    : widget.competizione.id == 6 || widget.competizione.id == 7
                    ? 'europa'
                    : widget.competizione.id == 8
                    ? 'supercup'
                    : null,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: 50,
            child: Padding(
              padding: EdgeInsets.only(right: 16),
              child: Text(
                'Pun',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontFamily: widget.competizione.id == 5
                      ? 'champions'
                      : widget.competizione.id == 6 ||
                            widget.competizione.id == 7
                      ? 'europa'
                      : widget.competizione.id == 8
                      ? 'supercup'
                      : null,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<Squadra> getSquadra(
    SquadreProvider provider,
    int idSquadra, {
    String? idNazionale,
  }) async {
    List<Squadra> squadre = await _squadreFuture;

    for (var squadra in squadre) {
      if (squadra.id == idSquadra) {
        return squadra;
      }
    }

    if (widget.competizione.id == 17 || widget.competizione.id == 18) {
      final nazionaliProvider = Provider.of<NazionaliProvider>(
        context,
        listen: false,
      );
      final nazionali = await nazionaliProvider.fetchNazionali(
        widget.campionato,
      );
      for (var n in nazionali) {
        final idMatch =
            idNazionale != null &&
            idNazionale.isNotEmpty &&
            n.id == idNazionale;
        final hashMatch = n.nome.hashCode.abs() == idSquadra;
        if (idMatch || hashMatch) {
          final emptyFormazione = Formazione(
            titolari: [],
            panchina: [],
            indisponibili: [],
            nonConvocati: [],
            allenatore: '',
            modulo: '',
          );
          return Squadra(
            id: n.nome.hashCode.abs(),
            nome: n.nome,
            cod: n.codNazione,
            citta: '',
            stadio: '',
            campionato: widget.campionato,
            categoria: n.categoria,
            colori: n.colori,
            formazione: emptyFormazione,
            formazioneOld: emptyFormazione,
            indisponibili: [],
            competizioni: n.competizioni,
          );
        }
      }
    }

    throw Exception('Squadra non trovata');
  }
}
