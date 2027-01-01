// Shared app state: selected season and race (shared by every race carousel),
// and the Profile settings stored on the device (favourites, default season, appearance).
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/race.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

class AppState extends ChangeNotifier {
  AppState(this.api, {AuthService? auth}) : auth = auth ?? UnavailableAuthService();
  final ApiClient api;

  /// Fantasy Mode login (Firebase, test login, or not set up).
  final AuthService auth;

  /// Login token for the Fantasy endpoints; throws when signed out.
  Future<String> fantasyToken() async {
    final t = await auth.idToken();
    if (t == null) throw ApiException('Please sign in to use Fantasy Mode.');
    return t;
  }

  List<int> seasons = [];
  int? season;
  List<Race> races = [];
  int? round;
  bool loading = true;
  Object? error;

  String? favouriteDriver; // driver code, e.g. "NOR"
  String? favouriteTeam; // dataset team name
  int? defaultSeason;
  ThemeMode themeMode = ThemeMode.dark; // Appearance: dark (default), light or same as the device
  SharedPreferences? _prefs;

  /// Saved name ("dark", "light", "system") -> ThemeMode; unknown or missing = dark.
  static ThemeMode themeModeFromName(String? name) =>
      ThemeMode.values.where((m) => m.name == name).firstOrNull ?? ThemeMode.dark;

  Race? get race {
    for (final r in races) {
      if (r.round == round) return r;
    }
    return null;
  }

  int get latestSeason => seasons.isEmpty ? DateTime.now().year : seasons.last;

  Future<void> init() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      _prefs ??= await SharedPreferences.getInstance();
      favouriteDriver = _prefs!.getString('favourite_driver');
      favouriteTeam = _prefs!.getString('favourite_team');
      defaultSeason = _prefs!.getInt('default_season');
      themeMode = themeModeFromName(_prefs!.getString('theme_mode'));
      seasons = await api.seasons();
      final start = (defaultSeason != null && seasons.contains(defaultSeason)) ? defaultSeason! : seasons.last;
      await _loadSeason(start);
    } catch (e) {
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _loadSeason(int s) async {
    final list = await api.races(s);
    season = s;
    races = list;
    round = list.isEmpty ? null : list.last.round; // latest race of the season
  }

  Future<void> setSeason(int s) async {
    if (s == season) return;
    try {
      await _loadSeason(s);
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }

  void setRound(int r) {
    if (r == round) return;
    round = r;
    notifyListeners();
  }

  Future<void> setFavouriteDriver(String? code) async {
    favouriteDriver = code;
    code == null ? await _prefs?.remove('favourite_driver') : await _prefs?.setString('favourite_driver', code);
    notifyListeners();
  }

  Future<void> setFavouriteTeam(String? team) async {
    favouriteTeam = team;
    team == null ? await _prefs?.remove('favourite_team') : await _prefs?.setString('favourite_team', team);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    await _prefs?.setString('theme_mode', m.name);
    notifyListeners();
  }

  Future<void> setDefaultSeason(int? s) async {
    defaultSeason = s;
    s == null ? await _prefs?.remove('default_season') : await _prefs?.setInt('default_season', s);
    notifyListeners();
  }
}

/// Makes [AppState] available to every screen: `AppScope.of(context)`.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Read without rebuilding when the state changes (e.g. in callbacks).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
