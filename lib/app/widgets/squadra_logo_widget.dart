import 'package:flutter/material.dart';
import 'package:ligaduck/app/service/models/squadra.dart';
import 'package:ligaduck/services/commonService.dart';

/// Widget riutilizzabile per mostrare il logo di una squadra con placeholder colorato
class SquadraLogoWidget extends StatelessWidget {
  final String codSquadra;
  final Squadra? squadra;
  final double size;
  final BoxFit fit;

  /// Se valorizzato, usa la bandiera della nazione (in un cerchio) come fallback
  final String? nomeNazionale;

  const SquadraLogoWidget({
    super.key,
    required this.codSquadra,
    this.squadra,
    this.size = 50,
    this.fit = BoxFit.contain,
    this.nomeNazionale,
  });

  @override
  Widget build(BuildContext context) {
    // Per le nazionali mostra sempre la bandiera in cerchio, come per i giocatori
    if (nomeNazionale != null) {
      return CircleAvatar(
        radius: size / 3,
        backgroundImage: NetworkImage(CommonService.getFlagUrl(nomeNazionale!)),
        onBackgroundImageError: (_, _) {},
      );
    }

    return Image.asset(
      'assets/squadre/$codSquadra.png',
      fit: fit,
      height: size,
      width: size,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          'assets/nations/$codSquadra.png',
          fit: fit,
          height: size,
          width: size,
          errorBuilder: (context, error2, stackTrace2) {
            List<Color> teamColors = getSquadraColors(squadra, codSquadra);
            return SizedBox(
              width: size,
              height: size,
              child: Center(
                child: ShaderMask(
                  shaderCallback: (bounds) {
                    return LinearGradient(
                      colors: teamColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds);
                  },
                  child: Icon(
                    Icons.shield,
                    size: size * 0.86,
                    color: Colors.white,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Funzione helper per ottenere i colori sociali dalla squadra
List<Color> getSquadraColors(Squadra? squadra, String codSquadra) {
  if (squadra != null && squadra.colori.isNotEmpty) {
    final teamColors = squadra.colori
        .map(_parseSquadraColor)
        .whereType<Color>()
        .toList();

    if (teamColors.isNotEmpty) {
      if (teamColors.length == 1) {
        teamColors.add(teamColors[0].withOpacity(0.7));
      }
      return teamColors;
    }
  }

  // Fallback: genera colori basati su hash del codice squadra per consistenza
  int hash = codSquadra.hashCode;
  int hue = (hash % 360).abs();

  Color primaryColor = HSVColor.fromAHSV(
    1.0,
    hue.toDouble(),
    0.7,
    0.8,
  ).toColor();
  Color secondaryColor = HSVColor.fromAHSV(
    1.0,
    hue.toDouble(),
    0.8,
    0.6,
  ).toColor();

  return [primaryColor, secondaryColor];
}

Color? _parseSquadraColor(String value) {
  return CommonService.parseTeamColor(value);
}

/// Funzione helper per creare un errorBuilder standard per i loghi delle squadre
Widget Function(BuildContext, Object, StackTrace?)
createSquadraLogoErrorBuilder({
  required String codSquadra,
  Squadra? squadra,
  required double size,
}) {
  return (context, error, stackTrace) {
    List<Color> teamColors = getSquadraColors(squadra, codSquadra);
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: teamColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds);
          },
          child: Icon(Icons.shield, size: size * 0.65, color: Colors.white),
        ),
      ),
    );
  };
}
