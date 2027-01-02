// One method per backend endpoint (see backend/main.py).
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/fantasy.dart';
import '../models/json.dart';
import '../models/next_race.dart';
import '../models/prediction.dart';
import '../models/race.dart';
import '../models/stats.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? apiBaseUrl;

  final http.Client _client;
  final String baseUrl;
  static const _timeout = Duration(seconds: 20);

  // Historical data rarely changes while the app runs, so GET responses are
  // cached in memory until AppState.refresh finds new race data (clearCache).
  // Prediction history and the next race are never cached (they can change).
  final Map<String, Object?> _cache = {};
  void clearCache() => _cache.clear();

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Future<dynamic> _get(String path, {Map<String, String>? query, bool cache = true, bool fresh = false}) async {
    final uri = _uri(path, query);
    final key = uri.toString();
    if (cache && !fresh && _cache.containsKey(key)) return _cache[key];
    final data = await _send(() => _client.get(uri));
    if (cache) _cache[key] = data;
    return data;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('The server took too long to answer. Please try again.');
    } catch (_) {
      throw ApiException('Could not reach the server at $baseUrl. Is the backend running?');
    }
    // Decode as UTF-8 explicitly (e.g. "São Paulo").
    final body = res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    throw ApiException(_errorMessage(body, res.statusCode), statusCode: res.statusCode);
  }

  static String _errorMessage(Object? body, int status) {
    if (body is Map && body['detail'] != null) {
      final d = body['detail'];
      if (d is String) return d;
      if (d is List && d.isNotEmpty && d.first is Map) return '${(d.first as Map)['msg']}';
    }
    return 'Request failed (HTTP $status).';
  }

  // ---- Seasons and races ----
  // [fresh] asks the server again instead of using the cached answer.
  Future<List<int>> seasons({bool fresh = false}) async {
    final j = await _get('/seasons', fresh: fresh) as Json;
    return (j['seasons'] as List).map((e) => asInt(e)!).toList();
  }

  Future<List<Race>> races(int season, {bool fresh = false}) async {
    final j = await _get('/seasons/$season/races', fresh: fresh) as Json;
    return asList(j['races']).map((r) => Race.fromJson(season, r)).toList();
  }

  Future<RaceResults> results(int season, int round) async =>
      RaceResults.fromJson(await _get('/results/$season/$round') as Json);

  // ---- Statistics ----
  Future<Standings> driverStandings(int season, {int? afterRound}) async => Standings.fromJson(
      await _get('/standings/drivers/$season',
          query: afterRound == null ? null : {'after_round': '$afterRound'}) as Json);

  Future<Standings> teamStandings(int season, {int? afterRound}) async => Standings.fromJson(
      await _get('/standings/teams/$season',
          query: afterRound == null ? null : {'after_round': '$afterRound'}) as Json);

  Future<Comparison> compare(int season, List<String> drivers) async => Comparison.fromJson(
      await _get('/compare/drivers/$season', query: {'drivers': drivers.join(',')}) as Json);

  Future<DriverDetails> driver(String code, {int? season}) async => DriverDetails.fromJson(
      await _get('/drivers/$code', query: season == null ? null : {'season': '$season'}) as Json);

  Future<TeamDetails> team(String name, {int? season}) async => TeamDetails.fromJson(await _get(
      '/teams/${Uri.encodeComponent(name)}',
      query: season == null ? null : {'season': '$season'}) as Json);

  // ---- Predictions ----
  Future<RacePrediction> predict(int season, int round) async =>
      RacePrediction.fromJson(await _get('/predict/$season/$round') as Json);

  /// POST /predict/upcoming. [save] = false for what-if requests, so they are
  /// not stored in the prediction history.
  Future<RacePrediction> predictUpcoming({
    required int season,
    required int round,
    required String event,
    required List<UpcomingEntry> entries,
    bool save = false,
  }) async {
    final body = jsonEncode({
      'season': season,
      'round': round,
      'event': event,
      'entries': entries.map((e) => e.toJson()).toList(),
    });
    final j = await _send(() => _client.post(
          _uri('/predict/upcoming', {'save': '$save'}),
          headers: {'Content-Type': 'application/json'},
          body: body,
        ));
    return RacePrediction.fromJson(j as Json);
  }

  /// Qualifying prediction (pole / top 10) from information before qualifying.
  Future<QualifyingPrediction> predictQualifying(int season, int round) async =>
      QualifyingPrediction.fromJson(await _get('/predict/qualifying/$season/$round') as Json);

  /// POST /predict/qualifying/upcoming: line-up only, never saved by the backend.
  Future<QualifyingPrediction> predictQualifyingUpcoming({
    required int season,
    required int round,
    required String event,
    required List<LineupEntry> entries,
  }) async {
    final body = jsonEncode({
      'season': season,
      'round': round,
      'event': event,
      'entries': entries.map((e) => e.toJson()).toList(),
    });
    final j = await _send(() => _client.post(
          _uri('/predict/qualifying/upcoming'),
          headers: {'Content-Type': 'application/json'},
          body: body,
        ));
    return QualifyingPrediction.fromJson(j as Json);
  }

  /// The next race with its prediction; null when the calendar has none.
  Future<NextRace?> nextRace() async => NextRace.fromJson(await _get('/upcoming', cache: false) as Json);

  Future<ModelInfo> modelInfo() async => ModelInfo.fromJson(await _get('/model/info') as Json);

  Future<PredictionHistory> history(int season) async =>
      PredictionHistory.fromJson(await _get('/predictions/history/$season', cache: false) as Json);

  // ---- Fantasy Mode (login token from AuthService.idToken) ----
  Map<String, String> _auth(String token) => {'Authorization': 'Bearer $token'};

  Future<FantasyRules> fantasyRules() async => FantasyRules.fromJson(await _get('/fantasy/rules') as Json);

  Future<FantasySeason> fantasySeason(int season, String token) async =>
      FantasySeason.fromJson(await _send(() => _client.get(_uri('/fantasy/$season'), headers: _auth(token))) as Json);

  Future<FantasyRace> fantasyRace(int season, int round, String token) async => FantasyRace.fromJson(
      await _send(() => _client.get(_uri('/fantasy/$season/$round'), headers: _auth(token))) as Json);

  /// Saves the team. Replay races lock when saved.
  Future<FantasyRace> saveFantasyTeam(int season, int round, String token,
      {required List<String> drivers, required String constructor}) async {
    final j = await _send(() => _client.put(
          _uri('/fantasy/$season/$round/team'),
          headers: {..._auth(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'drivers': drivers, 'constructor': constructor}),
        ));
    return FantasyRace.fromJson(j as Json);
  }
}
