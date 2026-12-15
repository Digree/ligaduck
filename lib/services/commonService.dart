import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:ligaduck/app/service/models/squadra.dart';
import '../app/models/partita/partita_formazione_model.dart';

class CommonService {
  /// Decodifica i nomi dei giocatori per gestire i caratteri speciali
  static String decodePlayerName(String playerName) {
    if (playerName.isEmpty) return playerName;

    try {
      // Applica la decodifica iterativamente finché il risultato non si stabilizza
      String current = playerName;
      String previous = '';
      int maxIterations = 3; // Limite per evitare loop infiniti
      int iterations = 0;

      while (current != previous && iterations < maxIterations) {
        previous = current;

        try {
          final bytes = latin1.encode(current);
          final decoded = utf8.decode(bytes);

          // Se la decodifica produce caratteri di sostituzione, fermati
          if (decoded.contains('�')) {
            break;
          }

          current = decoded;
          iterations++;
        } catch (e) {
          // Se la decodifica fallisce, fermati
          break;
        }
      }

      // Se abbiamo ottenuto un miglioramento, usalo
      if (current != playerName && !current.contains('�')) {
        return current;
      }
    } catch (e) {
      // Se fallisce, continua con la logica di fallback
    }

    try {
      // Fallback: usa la vecchia logica di sostituzione manuale
      String clean = playerName.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');

      return clean
          // Caratteri accentati minuscoli
          .replaceAll('Ã¡', 'á')
          .replaceAll('Ã©', 'é')
          .replaceAll('Ã­', 'í')
          .replaceAll('Ã³', 'ó')
          .replaceAll('Ãº', 'ú')
          .replaceAll('Ã½', 'ý')
          // Caratteri gravi minuscoli
          .replaceAll('Ã ', 'à')
          .replaceAll('Ã¨', 'è')
          .replaceAll('Ã¬', 'ì')
          .replaceAll('Ã²', 'ò')
          .replaceAll('Ã¹', 'ù')
          // Caratteri circonflessi minuscoli
          .replaceAll('Ã¢', 'â')
          .replaceAll('Ãª', 'ê')
          .replaceAll('Ã®', 'î')
          .replaceAll('Ã´', 'ô')
          .replaceAll('Ã»', 'û')
          // Altri caratteri speciali minuscoli
          .replaceAll('Ã£', 'ã')
          .replaceAll('Ã±', 'ñ')
          .replaceAll('Ã§', 'ç')
          .replaceAll('Ã¤', 'ä')
          .replaceAll('Ã«', 'ë')
          .replaceAll('Ã¯', 'ï')
          .replaceAll('Ã¶', 'ö')
          .replaceAll('Ã¼', 'ü')
          .replaceAll('Ã¥', 'å')
          .replaceAll('Ã¸', 'ø')
          // Altri caratteri speciali maiuscoli
          .replaceAll('\u00c3\u0081', 'Á')
          .replaceAll('\u00c3\u0089', 'É')
          .replaceAll('\u00c3\u008d', 'Í')
          .replaceAll('\u00c3\u0093', 'Ó')
          .replaceAll('\u00c3\u009a', 'Ú')
          .replaceAll('\u00c3\u0087', 'Ç')
          .replaceAll('\u00c3\u0091', 'Ñ')
          .replaceAll('\u00c3\u0080', 'À')
          .replaceAll('\u00c3\u0088', 'È')
          .replaceAll('\u00c3\u008c', 'Ì')
          .replaceAll('\u00c3\u0092', 'Ò')
          .replaceAll('\u00c3\u0099', 'Ù')
          .replaceAll('\u00c3\u0082', 'Â')
          .replaceAll('\u00c3\u008a', 'Ê')
          .replaceAll('\u00c3\u008e', 'Î')
          .replaceAll('\u00c3\u0094', 'Ô')
          .replaceAll('\u00c3\u009b', 'Û')
          .replaceAll('\u00c3\u0084', 'Ä')
          .replaceAll('\u00c3\u008b', 'Ë')
          .replaceAll('\u00c3\u008f', 'Ï')
          .replaceAll('\u00c3\u0096', 'Ö')
          .replaceAll('\u00c3\u009c', 'Ü')
          // Altri caratteri speciali
          .replaceAll('Ã†', 'Æ')
          .replaceAll('ÃŸ', 'ß')
          .replaceAll('Ã°', 'ð')
          .replaceAll('Ã¾', 'þ')
          // Caratteri dell'Europa dell'Est
          .replaceAll('Å¡', 'š')
          .replaceAll('Å¾', 'ž')
          .replaceAll('Ä‡', 'ć')
          .replaceAll('Äč', 'č')
          .replaceAll('Å™', 'ř')
          .replaceAll('Åˆ', 'ň')
          .replaceAll('Ä›', 'ě')
          .replaceAll('Å¯', 'ů')
          .replaceAll('Ä…', 'ą')
          .replaceAll('Ä™', 'ę')
          .replaceAll('Å‚', 'ł')
          .replaceAll('Åƒ', 'ń')
          .replaceAll('Å›', 'ś')
          .replaceAll('Åº', 'ź')
          .replaceAll('Å¼', 'ż');
    } catch (e) {
      // Se anche la logica di fallback fallisce, ritorna il nome originale
      return playerName;
    }
  }

  /// Ottiene il colore della squadra basato sul modello e tipo
  static Color getSquadraColor(
    PartitaFormazioneModel model,
    String type, {
    bool forText = false,
  }) {
    if (model.coloriSquadra == null || model.coloriSquadra!.isEmpty) {
      return Colors.blueAccent; // Colore di default
    }

    String? colorName;
    if (type == 'primary') {
      colorName = model.coloriSquadra!.first;
    } else if (type == 'secondary') {
      List<String> colors = model.coloriSquadra!;
      if (colors.length > 1) {
        colorName = colors[1];
      } else {
        colorName = colors.first;
      }
    }

    if (colorName == null) return Colors.blueAccent;

    // Se il colore primario è bianco e siamo in un testo, usa il colore secondario
    if (forText &&
        type == 'primary' &&
        colorName.toLowerCase() == 'bianco' &&
        model.coloriSquadra!.length > 1) {
      return parseTeamColor(model.coloriSquadra![1]) ?? Colors.blueAccent;
    }

    return parseTeamColor(colorName) ?? Colors.blueAccent;
  }

  static Color? parseTeamColor(String value) {
    const colorMap = {
      'rosso': Colors.red,
      'verde': Colors.green,
      'blu': Colors.blueAccent,
      'blu scuro': Color(0xFF0D47A1),
      'giallo': Color(0xFFFDD835),
      'arancione': Color(0xFFE65100),
      'viola': Color(0xFF6A1B9A),
      'nero': Colors.black,
      'bianco': Colors.white,
      'grigio': Colors.grey,
      'fucsia': Color(0xFFC2185B),
      'rosa': Color(0xFFFF93B7),
      'ciano': Color(0xFF4FC3F7),
      'marrone': Color(0xFF7A3622),
    };

    final normalized = value.trim().toLowerCase();
    final namedColor = colorMap[normalized];
    if (namedColor != null) return namedColor;

    var hex = normalized;
    if (hex.startsWith('#')) {
      hex = hex.substring(1);
    } else if (hex.startsWith('0x')) {
      hex = hex.substring(2);
    }
    if (!RegExp(r'^[0-9a-f]{6}([0-9a-f]{2})?$').hasMatch(hex)) {
      return null;
    }

    final colorValue = int.parse(hex, radix: 16);
    return Color(hex.length == 6 ? 0xFF000000 | colorValue : colorValue);
  }

  static Color lightenColor(Color color, [double amount = 0.65]) {
    return Color.lerp(color, Colors.white, amount) ?? color;
  }

  /// Genera l'URL della bandiera da FlagCDN
  static String getFlagUrl(String nazioneNome) {
    String countryCode = getCountryCode(nazioneNome.toLowerCase());
    return 'https://flagcdn.com/w80/$countryCode.png';
  }

  /// Converte il nome della nazione in codice ISO del paese
  static String getCountryCode(String nazioneNome) {
    final Map<String, String> countryMap = {
      // ... (tutta la mappa countryMap copiata da squadrePage.dart) ...
      'italia': 'it',
      'france': 'fr',
      'francia': 'fr',
      'spain': 'es',
      'spagna': 'es',
      'germany': 'de',
      'germania': 'de',
      'england': 'gb-eng',
      'inghilterra': 'gb-eng',
      'portugal': 'pt',
      'portogallo': 'pt',
      'netherlands': 'nl',
      'paesi bassi': 'nl',
      'olanda': 'nl',
      'belgium': 'be',
      'belgio': 'be',
      'belarus': 'by',
      'bielorussia': 'by',
      'austria': 'at',
      'switzerland': 'ch',
      'svizzera': 'ch',
      'croatia': 'hr',
      'croazia': 'hr',
      'cipro': 'cy',
      'cyprus': 'cy',
      'poland': 'pl',
      'polonia': 'pl',
      'sweden': 'se',
      'svezia': 'se',
      'norway': 'no',
      'norvegia': 'no',
      'denmark': 'dk',
      'danimarca': 'dk',
      'greece': 'gr',
      'grecia': 'gr',
      'turkey': 'tr',
      'turchia': 'tr',
      'russia': 'ru',
      'ucraina': 'ua',
      'ukraine': 'ua',
      'brazil': 'br',
      'brasile': 'br',
      'argentina': 'ar',
      'uruguay': 'uy',
      'colombia': 'co',
      'chile': 'cl',
      'paraguay': 'py',
      'peru': 'pe',
      'perù': 'pe',
      'ecuador': 'ec',
      'venezuela': 've',
      'mexico': 'mx',
      'messico': 'mx',
      'united states': 'us',
      'stati uniti': 'us',
      'usa': 'us',
      'canada': 'ca',
      'morocco': 'ma',
      'marocco': 'ma',
      'algeria': 'dz',
      'tunisia': 'tn',
      'egypt': 'eg',
      'egitto': 'eg',
      'nigeria': 'ng',
      'ghana': 'gh',
      'senegal': 'sn',
      'cameroon': 'cm',
      'camerun': 'cm',
      'ivory coast': 'ci',
      'costa d\'avorio': 'ci',
      'costa rica': 'cr',
      'south africa': 'za',
      'sudafrica': 'za',
      'japan': 'jp',
      'giappone': 'jp',
      'jamaica': 'jm',
      'giamaica': 'jm',
      'south korea': 'kr',
      'corea del sud': 'kr',
      'china': 'cn',
      'cina': 'cn',
      'india': 'in',
      'indonesia': 'id',
      'australia': 'au',
      'iran': 'ir',
      'saudi arabia': 'sa',
      'arabia saudita': 'sa',
      'emirati arabi uniti': 'ae',
      'united arab emirates': 'ae',
      'nuova zelanda': 'nz',
      'new zealand': 'nz',
      'filippine': 'ph',
      'philippines': 'ph',
      'czech republic': 'cz',
      'repubblica ceca': 'cz',
      'slovakia': 'sk',
      'slovacchia': 'sk',
      'hungary': 'hu',
      'ungheria': 'hu',
      'romania': 'ro',
      'bulgaria': 'bg',
      'serbia': 'rs',
      'bosnia and herzegovina': 'ba',
      'bosnia': 'ba',
      'slovenia': 'si',
      'north macedonia': 'mk',
      'macedonia': 'mk',
      'albania': 'al',
      'montenegro': 'me',
      'kosovo': 'xk',
      'finland': 'fi',
      'finlandia': 'fi',
      'estonia': 'ee',
      'latvia': 'lv',
      'lithuania': 'lt',
      'lituania': 'lt',
      'ireland': 'ie',
      'irlanda': 'ie',
      'scotland': 'gb-sct',
      'scozia': 'gb-sct',
      'wales': 'gb-wls',
      'galles': 'gb-wls',
      'iceland': 'is',
      'islanda': 'is',
      'israele': 'il',
      'siria': 'sy',
      'syria': 'sy',
      'armenia': 'am',
    };

    if (countryMap.containsKey(nazioneNome)) {
      return countryMap[nazioneNome]!;
    }

    // Prova match parziali solo se la nazione inizia con la chiave
    for (String key in countryMap.keys) {
      if (nazioneNome.startsWith(key)) {
        return countryMap[key]!;
      }
    }

    if (nazioneNome.length >= 2) {
      return nazioneNome.substring(0, 2);
    }

    return 'it';
  }

  static Color getColor(String type, Squadra squadra) {
    final int? colorIndex;
    if (type.contains('primary')) {
      colorIndex = 0;
    } else if (type.contains('secondary')) {
      colorIndex = 1;
    } else if (type.contains('tertiary')) {
      colorIndex = 2;
    } else {
      return Colors.grey;
    }

    if (colorIndex >= squadra.colori.length) return Colors.grey;
    return parseTeamColor(squadra.colori[colorIndex]) ?? Colors.grey;
  }
}
