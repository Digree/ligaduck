import 'package:flutter/material.dart';
import 'package:ligaduck/app/widgets/liquid_glass_close_button.dart';
import 'package:ligaduck/app/widgets/platform_glass.dart';
import 'package:native_liquid_glass/native_liquid_glass.dart';
import 'package:ligaduck/app/service/giocatori_provider.dart';
import 'package:ligaduck/app/service/models/giocatore.dart';
import 'package:ligaduck/app/service/models/nazionale.dart';
import 'package:ligaduck/app/service/squadre_provider.dart';
import 'package:ligaduck/app/service/nazionali_provider.dart';
import 'package:ligaduck/app/service/models/squadra.dart';
import 'package:ligaduck/app/widgets/squadra_logo_widget.dart';
import 'package:ligaduck/app/widgets/search_giocatori_widgets.dart';
import 'package:ligaduck/services/commonService.dart';
import 'package:provider/provider.dart';
import 'package:ligaduck/app/squadre/squadre_page.dart';
import 'package:ligaduck/app/squadre/giocatore_page.dart';

class SearchPage extends StatefulWidget {
  final String campionato;

  const SearchPage({super.key, required this.campionato});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchType = 'Giocatori'; // Default selection
  String? _selectedNazione;
  String? _selectedNazioneSquadre;
  String? _selectedRuolo;
  List<String> _nazionalita = ['Tutte'];
  List<String> _nazionalitaSquadre = ['Tutte'];
  List<Giocatore> _risultatiRicerca = [];
  List<Squadra> _risultatiRicercaSquadre = [];
  List<Nazionale> _nazionali = [];
  bool _isSearching = false;
  bool _hasSearched = false;
  List<Squadra> _squadre = [];
  String _sortType = 'Nome'; // Tipo di ordinamento: Nome, Squadra, Nazione
  final Set<int> _selectedNumeriMaglia = {};
  static const _limitiEta = RangeValues(16, 30);
  RangeValues _selectedEta = _limitiEta;

  @override
  void initState() {
    super.initState();
    _loadNazionalita();
    _loadNazionalitaSquadre();
    _loadSquadre();
    _loadNazionali();
  }

  Future<void> _loadSquadre() async {
    final provider = Provider.of<SquadreProvider>(context, listen: false);
    try {
      final squadre = await provider.fetchSquadre(widget.campionato);
      setState(() {
        _squadre = squadre;
      });
    } catch (e) {
      print('Errore caricamento squadre: $e');
    }
  }

  Future<void> _loadNazionali() async {
    final provider = Provider.of<NazionaliProvider>(context, listen: false);
    try {
      final nazionali = await provider.fetchNazionali(widget.campionato);
      if (!mounted) return;
      setState(() {
        _nazionali = nazionali;
      });
    } catch (e) {
      debugPrint('Errore caricamento nazionali: $e');
    }
  }

  Future<void> _loadNazionalita() async {
    final provider = Provider.of<GiocatoriProvider>(context, listen: false);
    try {
      final nazioni = await provider.fetchNazioniGiocatori(
        widget.campionato,
        0,
      );
      // Filtra campi vuoti, capitalizza e ordina
      final nazioniProcessate =
          nazioni
              .where((n) => n.trim().isNotEmpty)
              .map((n) => n[0].toUpperCase() + n.substring(1).toLowerCase())
              .toList()
            ..sort();
      setState(() {
        _nazionalita = ['Tutte', ...nazioniProcessate];
      });
    } catch (e) {
      print('Errore caricamento nazionalità: $e');
    }
  }

  Future<void> _loadNazionalitaSquadre() async {
    final provider = Provider.of<SquadreProvider>(context, listen: false);
    try {
      final nazioni = await provider.fetchNazioniSquadre(widget.campionato);
      // Filtra campi vuoti, capitalizza e ordina
      final nazioniProcessate =
          nazioni
              .where((n) => n.trim().isNotEmpty)
              .map((n) => n[0].toUpperCase() + n.substring(1).toLowerCase())
              .toList()
            ..sort();
      setState(() {
        _nazionalitaSquadre = ['Tutte', ...nazioniProcessate];
      });
    } catch (e) {
      print('Errore caricamento nazionalità squadre: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    // Nascondi la tastiera
    FocusScope.of(context).unfocus();

    final searchQuery = _searchController.text.trim();

    if (_searchType == 'Giocatori') {
      setState(() {
        _isSearching = true;
        _hasSearched = true;
      });

      try {
        final provider = Provider.of<GiocatoriProvider>(context, listen: false);

        // Se il nome è vuoto, passa "all"
        final nomeRicerca = searchQuery.isEmpty ? 'all' : searchQuery;

        // Prepara parametri filtri
        String? nazioneParam =
            (_selectedNazione != null && _selectedNazione != 'Tutte')
            ? _selectedNazione
            : null;
        String? ruoloParam = _selectedRuolo;
        final intervalloEta = _selectedEta;

        final risultati = await provider.fetchGiocatoriByNome(
          widget.campionato,
          nomeRicerca,
          ruoloParam,
          nazioneParam,
          _selectedNumeriMaglia.isEmpty ? null : _selectedNumeriMaglia.toList(),
        );

        setState(() {
          _risultatiRicerca = risultati.where((giocatore) {
            final eta = giocatore.etaNelCampionato(widget.campionato);
            return eta >= intervalloEta.start &&
                (intervalloEta.end == _limitiEta.end ||
                    eta <= intervalloEta.end);
          }).toList();
          _isSearching = false;
        });
      } catch (e) {
        setState(() {
          _isSearching = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore durante la ricerca'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      // Ricerca squadre
      setState(() {
        _isSearching = true;
        _hasSearched = true;
      });

      try {
        final provider = Provider.of<SquadreProvider>(context, listen: false);

        // Se il nome è vuoto, passa "All"
        final nomeRicerca = searchQuery.isEmpty ? 'all' : searchQuery;

        // Prepara parametro nazione
        String? nazioneParam =
            (_selectedNazioneSquadre != null &&
                _selectedNazioneSquadre != 'Tutte')
            ? _selectedNazioneSquadre
            : null;

        final risultati = await provider.fetchSquadreByNome(
          widget.campionato,
          nomeRicerca,
          nazioneParam,
        );

        setState(() {
          _risultatiRicercaSquadre = risultati;
          _isSearching = false;
        });
      } catch (e) {
        setState(() {
          _isSearching = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore durante la ricerca'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _showFilterDialog() {
    var isWide = MediaQuery.of(context).size.width > 600;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.blueAccent.withOpacity(0.8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        final numeroController = TextEditingController();
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void addSelectedNumber() {
              FocusScope.of(context).unfocus();
              final number = int.tryParse(numeroController.text.trim());
              if (number != null && number >= 0) {
                setDialogState(() {
                  _selectedNumeriMaglia.add(number);
                });
                setState(() {});
                numeroController.clear();
              }
            }

            void resetFilters() {
              setDialogState(() {
                _selectedNazione = null;
                _selectedNazioneSquadre = null;
                _selectedRuolo = null;
                _selectedNumeriMaglia.clear();
                _selectedEta = _limitiEta;
              });
            }

            void applyFilters() {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Filtri applicati'),
                  backgroundColor: Colors.blueAccent,
                  duration: Duration(seconds: 2),
                ),
              );
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title with close button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filtri di ricerca',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                      _buildGlassIconButton(
                        icon: Icons.close,
                        symbol: 'xmark',
                        tooltip: 'Chiudi',
                        onPressed: () => Navigator.of(context).pop(),
                        size: 40,
                        fallback: IconButton(
                          icon: Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_searchType == 'Giocatori') ...[
                            // Dropdown Nazionalità
                            Text(
                              'Nazionalità',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedNazione,
                                  hint: Text(
                                    'Seleziona nazionalità',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                  isExpanded: true,
                                  icon: Icon(
                                    Icons.arrow_drop_down,
                                    color: Colors.white,
                                  ),
                                  items: _nazionalita.map((String value) {
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(value),
                                    );
                                  }).toList(),
                                  onChanged: (String? newValue) {
                                    setDialogState(() {
                                      _selectedNazione = newValue;
                                    });
                                  },
                                ),
                              ),
                            ),
                            SizedBox(height: 24),
                            // Radio button Ruoli
                            Padding(
                              padding: EdgeInsetsGeometry.only(bottom: 10),
                              child: Text(
                                'Ruolo',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildRoleFilterButton(
                                  'P',
                                  'Portiere',
                                  setDialogState,
                                ),
                                _buildRoleFilterButton(
                                  'D',
                                  'Difensore',
                                  setDialogState,
                                ),
                                _buildRoleFilterButton(
                                  'C',
                                  'Centrocampista',
                                  setDialogState,
                                ),
                                _buildRoleFilterButton(
                                  'A',
                                  'Attaccante',
                                  setDialogState,
                                ),
                                _buildRoleFilterButton(
                                  'All',
                                  'Allenatore',
                                  setDialogState,
                                ),
                              ],
                            ),
                            SizedBox(height: 24),
                            Text(
                              'Età',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              _selectedEta.end == _limitiEta.end
                                  ? '${_selectedEta.start.round()} anni o più'
                                  : 'Da ${_selectedEta.start.round()} a '
                                        '${_selectedEta.end.round()} anni',
                              style: TextStyle(color: Colors.white),
                            ),
                            RangeSlider(
                              values: _selectedEta,
                              min: _limitiEta.start,
                              max: _limitiEta.end,
                              divisions: 14,
                              activeColor: Colors.white,
                              inactiveColor: Colors.white30,
                              labels: RangeLabels(
                                '${_selectedEta.start.round()} anni',
                                _selectedEta.end == _limitiEta.end
                                    ? '30+ anni'
                                    : '${_selectedEta.end.round()} anni',
                              ),
                              semanticFormatterCallback: (value) =>
                                  value == _limitiEta.end
                                  ? '30 anni o più'
                                  : '${value.round()} anni',
                              onChanged: (values) {
                                setDialogState(() {
                                  _selectedEta = values;
                                });
                              },
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text(
                                  '16',
                                  style: TextStyle(color: Colors.white),
                                ),
                                Text(
                                  '30+',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                            SizedBox(height: 24),
                            // Numero maglia multi-select
                            Text(
                              'Numero maglia',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: numeroController,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    cursorColor: Colors.white,
                                    style: TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: 'Es. 10',
                                      hintStyle: TextStyle(
                                        color: Colors.white54,
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                          color: Colors.white.withOpacity(0.3),
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                          color: Colors.white,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                    ),
                                    onSubmitted: (value) {
                                      FocusScope.of(context).unfocus();
                                      final n = int.tryParse(value.trim());
                                      if (n != null && n >= 0) {
                                        setDialogState(() {
                                          _selectedNumeriMaglia.add(n);
                                        });
                                        setState(() {});
                                        numeroController.clear();
                                      }
                                    },
                                  ),
                                ),
                                SizedBox(width: 8),
                                Padding(
                                  padding: EdgeInsetsGeometry.only(
                                    top: isWide ? 10 : 30,
                                  ),
                                  child: _buildGlassTextButton(
                                    text: 'Aggiungi',
                                    color: Colors.white,
                                    foregroundColor: Colors.blueAccent,
                                    width: 104,
                                    height: 48,
                                    onPressed: addSelectedNumber,
                                    fallback: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.blueAccent,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                      onPressed: addSelectedNumber,
                                      child: Text('Aggiungi'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_selectedNumeriMaglia.isNotEmpty) ...[
                              SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children:
                                    (_selectedNumeriMaglia.toList()..sort())
                                        .map(
                                          (n) => _buildGlassNumberChip(
                                            n,
                                            onDeleted: () {
                                              setDialogState(
                                                () => _selectedNumeriMaglia
                                                    .remove(n),
                                              );
                                              setState(() {});
                                            },
                                          ),
                                        )
                                        .toList(),
                              ),
                            ],
                          ] else ...[
                            // Filtri per Squadre
                            Text(
                              'Nazionalità',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedNazioneSquadre,
                                  hint: Text(
                                    'Seleziona nazionalità',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                  isExpanded: true,
                                  icon: Icon(
                                    Icons.arrow_drop_down,
                                    color: Colors.white,
                                  ),
                                  items: _nazionalitaSquadre.map((
                                    String value,
                                  ) {
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(value),
                                    );
                                  }).toList(),
                                  onChanged: (String? newValue) {
                                    setDialogState(() {
                                      _selectedNazioneSquadre = newValue;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  // Actions
                  Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _buildGlassTextButton(
                          text: 'Azzera',
                          onPressed: resetFilters,
                          color: Colors.red,
                          width: 100,
                          height: 44,
                          fallback: _buildFallbackGlassButton(
                            text: 'Azzera',
                            onPressed: resetFilters,
                            color: Colors.red,
                          ),
                        ),
                        SizedBox(width: 8),
                        _buildGlassTextButton(
                          text: 'Applica',
                          onPressed: applyFilters,
                          color: Colors.blue,
                          width: 100,
                          height: 44,
                          fallback: _buildFallbackGlassButton(
                            text: 'Applica',
                            onPressed: applyFilters,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRoleFilterButton(
    String label,
    String role,
    StateSetter setDialogState,
  ) {
    final isSelected = _selectedRuolo == role;
    if (!NativeLiquidGlassUtils.supportsLiquidGlass) {
      return buildRuoloChip(label, role, _selectedRuolo, (selectedRole) {
        setDialogState(() {
          _selectedRuolo = selectedRole;
        });
      });
    }

    return _buildGlassTextButton(
      text: label,
      color: isSelected ? Colors.blueAccent : Colors.white,
      foregroundColor: isSelected ? Colors.white : Colors.blueAccent,
      width: label == 'All' ? 64 : 48,
      height: 44,
      onPressed: () {
        setDialogState(() {
          _selectedRuolo = isSelected ? null : role;
        });
      },
    );
  }

  Widget _buildGlassTextButton({
    required String text,
    required VoidCallback onPressed,
    required Color color,
    Color foregroundColor = Colors.white,
    double width = 100,
    double height = 44,
    IconData? icon,
    String? symbol,
    Widget? fallback,
  }) {
    if (NativeLiquidGlassUtils.supportsLiquidGlass) {
      return LiquidGlassButton(
        label: text,
        onPressed: onPressed,
        icon: symbol == null
            ? (icon == null ? null : NativeLiquidGlassIcon.iconData(icon))
            : NativeLiquidGlassIcon.sfSymbol(symbol),
        width: width,
        height: height,
        tint: color,
        foregroundColor: foregroundColor,
        iconColor: foregroundColor,
        padding: EdgeInsets.symmetric(horizontal: width < 72 ? 4 : 12),
        imagePadding: 6,
        maxLines: 1,
        labelTextStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        style: LiquidGlassButtonStyle.prominentGlass,
        borderRadius: height / 2,
      );
    }

    if (fallback != null) return fallback;

    return SizedBox(
      width: width,
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: foregroundColor,
          padding: EdgeInsets.symmetric(horizontal: width < 72 ? 4 : 12),
        ),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Widget _buildFallbackGlassButton({
    required String text,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return ValueListenableBuilder<bool>(
      valueListenable: platformGlassFallbackEnabled,
      builder: (context, _, _) {
        final fallback = isPlatformGlassFallbackActive;
        return InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: PlatformGlassContainer(
            width: 100,
            height: 30,
            borderRadius: 12,
            blur: 15,
            border: 2,
            alignment: Alignment.center,
            linearGradient: LinearGradient(
              colors: fallback
                  ? const [Color(0xFFEAF4FF), Color(0xFFD4E8FF)]
                  : [color.withOpacity(0.6), color.withOpacity(0.3)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderGradient: LinearGradient(
              colors: fallback
                  ? const [Color(0xFF90CAF9), Color(0xFFBBDEFB)]
                  : [color.withOpacity(0.5), color.withOpacity(0.2)],
            ),
            child: Text(
              text,
              style: TextStyle(
                color: fallback ? const Color(0xFF17324D) : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGlassIconButton({
    required IconData icon,
    required String symbol,
    required String tooltip,
    required VoidCallback onPressed,
    double size = 48,
    double tintOpacity = 0.08,
    Widget? fallback,
  }) {
    if (NativeLiquidGlassUtils.supportsLiquidGlass) {
      return LiquidGlassButton.icon(
        icon: NativeLiquidGlassIcon.sfSymbol(symbol),
        onPressed: onPressed,
        size: size,
        iconSize: 22,
        iconColor: Colors.white,
        tint: Colors.blueAccent.withValues(alpha: tintOpacity),
        padding: const EdgeInsets.all(6),
        tooltip: tooltip,
        style: LiquidGlassButtonStyle.glass,
      );
    }

    return fallback ??
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white),
        );
  }

  Widget _buildGlassNumberChip(int number, {required VoidCallback onDeleted}) {
    if (!NativeLiquidGlassUtils.supportsLiquidGlass) {
      return Chip(
        label: Text(
          '#$number',
          style: TextStyle(
            color: Colors.blueAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        deleteIconColor: Colors.blueAccent,
        onDeleted: onDeleted,
      );
    }

    final chip = InkWell(
      onTap: onDeleted,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '#$number',
              style: TextStyle(
                color: Colors.blueAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.close, size: 16, color: Colors.blueAccent),
          ],
        ),
      ),
    );

    if (NativeLiquidGlassUtils.supportsLiquidGlass) {
      return LiquidGlassContainer(
        config: const LiquidGlassConfig(
          shape: LiquidGlassEffectShape.capsule,
          backgroundColor: Colors.white,
        ),
        child: SizedBox(width: 76, height: 36, child: Center(child: chip)),
      );
    }

    return chip;
  }

  Widget _buildRisultatiSection() {
    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.blueAccent),
            SizedBox(height: 16),
            Text(
              'Ricerca in corso...',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    if (!_hasSearched) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.blueAccent[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search, size: 64, color: Colors.grey[400]),
              SizedBox(height: 16),
              Text(
                'Risultati di ricerca',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'I risultati appariranno qui',
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      );
    }

    // Mostra risultati in base al tipo di ricerca
    if (_searchType == 'Giocatori') {
      return buildRisultatiGiocatori(
        risultati: _risultatiRicerca,
        squadre: _squadre,
        nazionali: _nazionali,
        campionato: widget.campionato,
        sortType: _sortType,
        onSortChanged: (newSort) {
          setState(() {
            _sortType = newSort;
          });
        },
        onGiocatoreTap: _openGiocatorePage,
      );
    } else {
      return _buildRisultatiSquadre();
    }
  }

  void _openGiocatorePage(Giocatore giocatore) {
    final carriera = findCarrieraCampionato(giocatore, widget.campionato);
    Squadra? squadra;
    for (final candidata in _squadre) {
      if (candidata.id == carriera?.idSquadra) {
        squadra = candidata;
        break;
      }
    }

    final primaryColor = squadra != null && squadra.colori.isNotEmpty
        ? CommonService.getColor('primary', squadra)
        : Colors.grey;
    final gradientColors = [
      primaryColor,
      if (squadra != null && squadra.colori.length > 1)
        CommonService.getColor('secondary', squadra)
      else
        primaryColor,
      if (squadra != null && squadra.colori.length > 2)
        CommonService.getColor('tertiary', squadra),
    ];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GiocatorePage(
          giocatore: giocatore,
          squadra: squadra,
          campionato: widget.campionato,
          gradientColors: gradientColors,
        ),
      ),
    );
  }

  Widget _buildRisultatiSquadre() {
    if (_risultatiRicercaSquadre.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.blueAccent[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
              SizedBox(height: 16),
              Text(
                'Nessun risultato trovato',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Prova a modificare i filtri o il termine di ricerca',
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      );
    }

    // Ordina i risultati in base al tipo selezionato
    List<Squadra> risultatiOrdinati = List.from(_risultatiRicercaSquadre);
    _sortRisultatiSquadre(risultatiOrdinati);

    return Container(
      decoration: BoxDecoration(
        color: Colors.blueAccent[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                Text(
                  'Trovate ${_risultatiRicercaSquadre.length} squadre',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueAccent,
                  ),
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Ordina per:',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.blueAccent.withOpacity(0.3),
                          ),
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.white,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _sortType,
                            isExpanded: true,
                            icon: Icon(
                              Icons.arrow_drop_down,
                              color: Colors.blueAccent,
                            ),
                            items: ['Nome', 'Nazione'].map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _sortType = newValue!;
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              itemCount: risultatiOrdinati.length,
              itemBuilder: (context, index) {
                return _buildSquadraCard(risultatiOrdinati[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _sortRisultatiSquadre(List<Squadra> risultati) {
    switch (_sortType) {
      case 'Nome':
        risultati.sort((a, b) => a.nome.compareTo(b.nome));
        break;
      case 'Nazione':
        risultati.sort((a, b) => a.categoria.compareTo(b.categoria));
        break;
      default:
        risultati.sort((a, b) => a.nome.compareTo(b.nome));
    }
  }

  Widget _buildSquadraCard(Squadra squadra) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final categoriaAggiornata = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  SquadrePage(campionato: widget.campionato, squadra: squadra),
            ),
          );
          if (categoriaAggiornata == true && mounted) {
            await _loadSquadre();
            if (_hasSearched && _searchType == 'Squadre') {
              await _performSearch();
            }
          }
        },
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Row(
            children: [
              // Logo squadra
              SquadraLogoWidget(
                codSquadra: squadra.cod,
                squadra: squadra,
                size: 40,
              ),
              SizedBox(width: 12),
              // Nome squadra
              Expanded(
                child: Text(
                  CommonService.decodePlayerName(squadra.nome),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              SizedBox(width: 8),
              // Bandiera nazione
              if (squadra.categoria.isNotEmpty)
                CircleAvatar(
                  radius: 16,
                  backgroundImage: NetworkImage(
                    CommonService.getFlagUrl(
                      _getNazioneBandiera(squadra.categoria),
                    ),
                  ),
                  onBackgroundImageError: (_, _) {},
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey[300]!, width: 1),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getNazioneBandiera(String categoria) {
    // Le categorie delle serie italiane devono mostrare la bandiera italiana.
    // startsWith tollera varianti come "SerieD", "Serie D " o "Serie D Girone A":
    // un match esatto fallito farebbe cadere getCountryCode sul fallback delle
    // prime 2 lettere ("se" -> bandiera svedese).
    final categoriaLower = categoria.toLowerCase().trim();
    if (categoriaLower.startsWith('serie')) {
      return 'italia';
    }
    return categoria;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueAccent,
        leading: LiquidGlassBackButton(onPressed: () => Navigator.pop(context)),
        title: Text('Ricerca', style: TextStyle(color: Colors.white)),
      ),
      body: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cerca...',
                      prefixIcon: Icon(Icons.search, color: Colors.blueAccent),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.blueAccent),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.blueAccent,
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.blueAccent.withOpacity(0.05),
                    ),
                    onSubmitted: (_) => _performSearch(),
                  ),
                ),
                SizedBox(width: 12),
                _buildGlassIconButton(
                  icon: Icons.filter_list,
                  symbol: 'line.3.horizontal.decrease',
                  tooltip: 'Filtri',
                  onPressed: _showFilterDialog,
                  size: 56,
                  tintOpacity: 0.8,
                  fallback: Container(
                    decoration: BoxDecoration(
                      color: Colors.blueAccent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.filter_list,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: _showFilterDialog,
                      tooltip: 'Filtri',
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            // Tipo di ricerca
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildGlassTextButton(
                  text: 'Giocatori',
                  color: _searchType == 'Giocatori'
                      ? Colors.blueAccent
                      : Colors.white,
                  foregroundColor: _searchType == 'Giocatori'
                      ? Colors.white
                      : Colors.blueAccent,
                  width: 132,
                  height: 44,
                  onPressed: () {
                    setState(() {
                      _searchType = 'Giocatori';
                    });
                  },
                  fallback: FilterChip(
                    label: Text(
                      'Giocatori',
                      style: TextStyle(
                        color: _searchType == 'Giocatori'
                            ? Colors.white
                            : Colors.blueAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    selected: _searchType == 'Giocatori',
                    onSelected: (_) =>
                        setState(() => _searchType = 'Giocatori'),
                    backgroundColor: Colors.white,
                    selectedColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: _searchType == 'Giocatori'
                            ? Colors.blueAccent
                            : Colors.blueAccent.withOpacity(0.3),
                      ),
                    ),
                  ),
                ),
                _buildGlassTextButton(
                  text: 'Squadre',
                  color: _searchType == 'Squadre'
                      ? Colors.blueAccent
                      : Colors.white,
                  foregroundColor: _searchType == 'Squadre'
                      ? Colors.white
                      : Colors.blueAccent,
                  width: 112,
                  height: 44,
                  onPressed: () {
                    setState(() {
                      _searchType = 'Squadre';
                    });
                  },
                  fallback: FilterChip(
                    label: Text(
                      'Squadre',
                      style: TextStyle(
                        color: _searchType == 'Squadre'
                            ? Colors.white
                            : Colors.blueAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    selected: _searchType == 'Squadre',
                    onSelected: (_) => setState(() => _searchType = 'Squadre'),
                    backgroundColor: Colors.white,
                    selectedColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: _searchType == 'Squadre'
                            ? Colors.blueAccent
                            : Colors.blueAccent.withOpacity(0.3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) => _buildGlassTextButton(
                text: 'Cerca',
                icon: Icons.search,
                symbol: 'magnifyingglass',
                onPressed: _performSearch,
                color: Colors.blueAccent,
                foregroundColor: Colors.white,
                width: constraints.maxWidth,
                height: 52,
                fallback: SizedBox(
                  width: constraints.maxWidth,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _performSearch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Cerca',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 20),
            // Risultati di ricerca
            Expanded(child: _buildRisultatiSection()),
          ],
        ),
      ),
    );
  }
}
