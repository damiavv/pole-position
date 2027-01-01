// Shared app state: selected season and race (shared by every race carousel),
// and the Profile settings stored on the device (favourites, default season, appearance,
// experience level) and whether the first-launch introduction is showing.
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/race.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

class AppState extends ChangeNotifier {
  AppState(this.api, {AuthService? auth, this.introOpen = false}) : auth = auth ?? UnavailableAuthService();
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
  String? experienceLevel; // 'new', 'casual' or 'expert'; null = not chosen yet
  SharedPreferences? _prefs;

  /// Saved name ("dark", "light", "system") -> ThemeMode; unknown or missing = dark.
  static ThemeMode themeModeFromName(String? name) =>
      ThemeMode.values.where((m) => m.name == name).firstOrNull ?? ThemeMode.dark;

  /// Experience levels shown in Profile (and in the first-launch introduction).
  static const experienceLevels = {'new': 'New to F1', 'casual': 'Casual fan', 'expert': 'Expert'};

  /// Beginner mode shows the extra explainer cards (e.g. "New to F1?" on Home).
  /// On until the user says they are a casual fan or an expert.
  bool get beginnerMode => experienceLevel == null || experienceLevel == 'new';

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
      final level = _prefs!.getString('experience_level');
      experienceLevel = experienceLevels.containsKey(level) ? level : null;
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

  Future<void> setExperienceLevel(String level) async {
    if (!experienceLevels.containsKey(level)) return;
    experienceLevel = level;
    await _prefs?.setString('experience_level', level);
    notifyListeners();
  }

  /// First-launch introduction (DESIGN.md section 4): shown once, reopened from Profile.
  bool introOpen;

  void openIntro() {
    introOpen = true;
    notifyListeners();
  }

  /// Start or Skip: close it and remember that it was seen.
  Future<void> finishIntro() async {
    introOpen = false;
    notifyListeners();
    (_prefs ??= await SharedPreferences.getInstance());
    await _prefs!.setBool(introDonePref, true);
  }

  static const introDonePref = 'intro_done';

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
