// Initials avatars (instead of copyrighted driver photos / team logos) and flags.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class DriverAvatar extends StatelessWidget {
  const DriverAvatar({super.key, required this.code, required this.team, this.size = 40, this.highlight = false});
  final String code;
  final String? team;
  final double size;
  final bool highlight; // favourite driver
  @override
  Widget build(BuildContext context) {
    final bg = AppColors.team(team);
    return Semantics(
      label: code,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: highlight ? Border.all(color: AppColors.coral, width: 3) : null,
        ),
        child: Text(code,
            style: TextStyle(color: AppColors.onColor(bg), fontSize: size * 0.3, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Team initials: "Red Bull Racing" -> "RBR", "McLaren" -> "MCL".
String teamInitials(String team) {
  final words = team.split(' ').where((w) => w.isNotEmpty).toList();
  if (words.length == 1) return team.substring(0, team.length < 3 ? team.length : 3).toUpperCase();
  return words.take(3).map((w) => w[0]).join().toUpperCase();
}

class TeamBadge extends StatelessWidget {
  const TeamBadge({super.key, required this.team, this.size = 40});
  final String team;
  final double size;
  @override
  Widget build(BuildContext context) {
    final bg = AppColors.team(team);
    return Semantics(
      label: team,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.28)),
        child: Text(teamInitials(team),
            style: TextStyle(color: AppColors.onColor(bg), fontSize: size * 0.3, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Round flag drawn from the emoji flag for a two-letter country code.
class FlagCircle extends StatelessWidget {
  const FlagCircle({super.key, required this.countryCode, this.size = 32});
  final String? countryCode;
  final double size;
  @override
  Widget build(BuildContext context) {
    final code = countryCode;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.chartSurface, shape: BoxShape.circle),
      child: code == null
          ? Icon(Icons.flag_rounded, size: size * 0.6, color: AppColors.maroon)
          : Text(
              String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65)),
              style: TextStyle(fontSize: size * 0.62, height: 1.1),
              semanticsLabel: code,
            ),
    );
  }
}
