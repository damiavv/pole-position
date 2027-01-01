// Initials avatars and flags. Since 2027-01-01 (my request) a driver photo or team
// logo is shown instead when its file is in assets/drivers/ or assets/teams/
// (names: assets/README.md); otherwise the initials avatar is used.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Which optional picture files are bundled with the app (read once at start-up).
class AvatarImages {
  AvatarImages._();
  static Set<String> available = {};

  static Future<void> load() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      available = manifest.listAssets().where((a) => a.endsWith('.png')).toSet();
    } catch (_) {
      available = {}; // no pictures: initials everywhere
    }
  }

  /// "Red Bull Racing" -> "red_bull_racing" (file name of the team logo).
  static String teamSlug(String team) =>
      team.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');

  static String? driver(String code) {
    final path = 'assets/drivers/${code.toUpperCase()}.png';
    return available.contains(path) ? path : null;
  }

  static String? team(String? team) {
    if (team == null) return null;
    final path = 'assets/teams/${teamSlug(team)}.png';
    return available.contains(path) ? path : null;
  }
}

class DriverAvatar extends StatelessWidget {
  const DriverAvatar({super.key, required this.code, required this.team, this.size = 40, this.highlight = false});
  final String code;
  final String? team;
  final double size;
  final bool highlight; // favourite driver
  @override
  Widget build(BuildContext context) {
    final bg = AppColors.team(team);
    final initials = Text(code, style: headingFont(color: AppColors.onColor(bg), fontSize: size * 0.36));
    final photo = AvatarImages.driver(code);
    if (photo != null) {
      // Photo inside a ring in the team colour; the favourite gets an extra red ring outside it.
      final ring = (size * 0.07).clamp(2.0, 4.0);
      Widget avatar = Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(ring),
        decoration: BoxDecoration(color: AppColors.teamOnDark(team), shape: BoxShape.circle),
        child: ClipOval(
          child: ColoredBox(
            color: bg,
            child: Image.asset(
              photo,
              width: size,
              height: size,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
              errorBuilder: (_, _, _) => Center(child: initials),
            ),
          ),
        ),
      );
      if (highlight) {
        avatar = Container(
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.primary, width: 2)),
          child: SizedBox(width: size - 7, height: size - 7, child: FittedBox(child: avatar)),
        );
      }
      return Semantics(label: code, excludeSemantics: true, child: avatar);
    }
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
          // Favourite: red ring (DESIGN.md v2, 2.3).
          border: highlight ? Border.all(color: AppColors.primary, width: 2.5) : null,
        ),
        child: initials,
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
    final initials = Text(teamInitials(team), style: headingFont(color: AppColors.onColor(bg), fontSize: size * 0.36));
    final logo = AvatarImages.team(team);
    return Semantics(
      label: team,
      excludeSemantics: true,
      child: logo == null
          ? Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.28)),
              child: initials,
            )
          // Logo on white (logos are made for light backgrounds) with a border in the team colour.
          : Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(size * 0.28),
                border: Border.all(color: AppColors.teamOnDark(team), width: (size * 0.06).clamp(1.5, 3.0)),
              ),
              child: Image.asset(
                logo,
                fit: BoxFit.contain,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => Center(child: FittedBox(child: initials)),
              ),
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
      decoration: BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle),
      child: code == null
          ? Icon(Icons.flag_rounded, size: size * 0.6, color: AppColors.textPrimary)
          : Text(
              String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65)),
              style: TextStyle(fontSize: size * 0.62, height: 1.1),
              semanticsLabel: code,
            ),
    );
  }
}
