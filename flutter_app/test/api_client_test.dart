// Unit tests for ApiClient and the JSON models, using a fake HTTP client
// (no backend needed). Run with: flutter test
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pole_position/models/prediction.dart';
import 'package:pole_position/models/race.dart';
import 'package:pole_position/services/api_client.dart';

import 'fake_backend.dart';

http.Response jsonResponse(Object body, [int status = 200]) =>
    // Like FastAPI: UTF-8 bytes, content-type without a charset.
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  test('races are decoded as UTF-8 and get short names and flags', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((req) async {
        expect(req.url.path, '/seasons/2021/races');
        return jsonResponse({
          'season': 2021,
          'races': [
            {'round': 19, 'event': 'São Paulo Grand Prix'},
          ],
        });
      }),
    );
    final races = await api.races(2021);
    expect(races.single.event, 'São Paulo Grand Prix');
    expect(races.single.shortName, 'SÃO PAULO GP');
    expect(races.single.countryCode, 'BR');
  });

  test('every event in the 2021–2026 data has a flag', () {
    expect(eventCountry.length, 30);
  });

  test('prediction parses chances, inputs and podium order', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((_) async => jsonResponse({
            'season': 2025,
            'round': 24,
            'event': 'Abu Dhabi Grand Prix',
            'unseen_season': false,
            'drivers': [
              {
                'rank': 1, 'driver': 'VER', 'driver_name': 'Max Verstappen', 'team': 'Red Bull Racing',
                'grid_position': 1, 'qualifying_position': 1, 'winner_chance': 0.43, 'podium_chance': 0.49,
                'inputs': {'grid_position': 1, 'qualifying_position': 1, 'driver_points_before': 364.0,
                  'constructor_points_before': 385.0, 'previous_finish': 1, 'recent_avg_finish': 1.67},
              },
              {
                'rank': 2, 'driver': 'NOR', 'driver_name': 'Lando Norris', 'team': 'McLaren',
                'grid_position': 2, 'qualifying_position': 2, 'winner_chance': 0.32, 'podium_chance': 0.51,
                'inputs': {'grid_position': 2, 'qualifying_position': 2, 'driver_points_before': 379.0,
                  'constructor_points_before': 742.0, 'previous_finish': null, 'recent_avg_finish': null},
              },
            ],
          })),
    );
    final p = await api.predict(2025, 24);
    expect(p.drivers.first.driver, 'VER');
    expect(p.drivers.first.inputs.recentAvgFinish, 1.67);
    expect(p.drivers[1].inputs.previousFinish, isNull);
    expect(p.byPodiumChance.first.driver, 'NOR'); // podium order differs from winner order
    expect(p.unseenSeason, isFalse);
  });

  test('unseen_season flag is read (missing = false)', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((req) async => jsonResponse({
            'season': req.url.pathSegments[1] == '2026' ? 2026 : 2024,
            'round': 1,
            'event': 'Australian Grand Prix',
            if (req.url.pathSegments[1] == '2026') 'unseen_season': true,
            'drivers': [],
          })),
    );
    expect((await api.predict(2026, 1)).unseenSeason, isTrue);
    expect((await api.predict(2024, 1)).unseenSeason, isFalse);
  });

  test('backend error detail becomes the exception message', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((_) async => jsonResponse({'detail': 'Season 2030 not found'}, 404)),
    );
    expect(
      () => api.races(2030),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'statusCode', 404)
          .having((e) => e.message, 'message', 'Season 2030 not found')),
    );
  });

  test('unreachable server gives a clear message', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((_) async => throw http.ClientException('connection refused')),
    );
    expect(() => api.seasons(), throwsA(isA<ApiException>()
        .having((e) => e.message, 'message', contains('Could not reach the server'))));
  });

  test('GET responses are cached, prediction history is not', () async {
    var calls = 0;
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((req) async {
        calls++;
        if (req.url.path.startsWith('/predictions/history')) {
          return jsonResponse({'season': 2025, 'races': [], 'summary': {}, 'note': ''});
        }
        return jsonResponse({'seasons': [2021, 2022]});
      }),
    );
    await api.seasons();
    await api.seasons();
    expect(calls, 1);
    await api.history(2025);
    await api.history(2025);
    expect(calls, 3);
  });

  test('what-if request sends save=false and the entries', () async {
    late http.Request sent;
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((req) async {
        sent = req;
        return jsonResponse({'season': 2025, 'round': 25, 'event': 'What-if race', 'drivers': []});
      }),
    );
    await api.predictUpcoming(season: 2025, round: 25, event: 'What-if race', entries: const []);
    expect(sent.method, 'POST');
    expect(sent.url.queryParameters['save'], 'false');
    expect(jsonDecode(sent.body)['round'], 25);
  });

  test('history reads source and unseen season', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((_) async => jsonResponse({
            'season': 2026,
            'unseen_season': true,
            'races': [
              {
                'round': 1, 'event': 'Australian Grand Prix', 'predicted_at': '2026-12-07T13:00:00+00:00',
                'times_predicted': 1, 'source': 'backfilled', 'unseen_season': true,
                'predicted_winner': {'driver': 'RUS', 'driver_name': 'George Russell', 'winner_chance': 0.49},
                'predicted_podium': [{'driver': 'RUS'}, {'driver': 'ANT'}, {'driver': 'HAD'}],
                'result': {'actual_winner': 'RUS', 'actual_podium': ['ANT', 'LEC', 'RUS'], 'winner_correct': true, 'podium_hits': 2},
              },
            ],
            'summary': {'races_predicted': 1, 'races_with_result': 1, 'winner_correct': 1, 'podium_hits': 2, 'podium_possible': 3},
            'note': '',
          })),
    );
    final h = await api.history(2026);
    expect(h.unseenSeason, isTrue);
    expect(h.races.single.backfilled, isTrue);
    expect(h.races.single.unseenSeason, isTrue);
    expect(h.races.single.podiumHits, 2);
  });

  test('qualifying prediction parses pole and top-10 chances and the real result', () async {
    final api = FakeBackend().api;
    final q = await api.predictQualifying(2026, 23);
    expect(q.event, 'Abu Dhabi Grand Prix');
    expect(q.unseenSeason, isTrue);
    expect(q.drivers.length, 22);
    expect(q.drivers.first.driver, 'NOR');
    expect(q.drivers.first.poleChance, 0.1828);
    expect(q.drivers.first.inputs.circuitAvgQuali, 3.6);
    expect(q.drivers.fold<double>(0, (t, d) => t + d.poleChance), closeTo(1, 0.01));
    expect(q.byTop10Chance.first.driver, 'ANT');
    expect(q.hasResult, isTrue);

    final info = await api.modelInfo();
    expect(info.qualifying!.poleModel, 'Logistic Regression');
    expect(info.qualifying!.test2025['pole']!.map((r) => r.correct), ['4 / 24', '5 / 24']);
    expect(info.qualifying!.test2026['pole']!.first.isBaseline, isTrue);
  });

  test('upcoming qualifying sends only the line-up', () async {
    late Map<String, dynamic> sent;
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.path, '/predict/qualifying/upcoming');
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        return jsonResponse({
          'season': 2026, 'round': 24, 'event': 'What-if race', 'unseen_season': true,
          'drivers': [
            {'rank': 1, 'driver': 'ANT', 'driver_name': 'Kimi Antonelli', 'team': 'Mercedes',
             'pole_chance': 0.6, 'top10_chance': 1.0, 'actual_qualifying_position': null, 'inputs': {}},
            {'rank': 2, 'driver': 'VER', 'driver_name': 'Max Verstappen', 'team': 'Red Bull Racing',
             'pole_chance': 0.4, 'top10_chance': 1.0, 'actual_qualifying_position': null, 'inputs': {}},
          ],
        });
      }),
    );
    final q = await api.predictQualifyingUpcoming(season: 2026, round: 24, event: 'What-if race', entries: const [
      LineupEntry(driver: 'ANT', driverName: 'Kimi Antonelli', team: 'Mercedes'),
      LineupEntry(driver: 'VER', driverName: 'Max Verstappen', team: 'Red Bull Racing'),
    ]);
    expect(sent['entries'], [
      {'driver': 'ANT', 'driver_name': 'Kimi Antonelli', 'team': 'Mercedes'},
      {'driver': 'VER', 'driver_name': 'Max Verstappen', 'team': 'Red Bull Racing'},
    ]);
    expect(q.hasResult, isFalse);
    expect(q.drivers.first.poleChance, 0.6);
  });

  test('Fantasy requests send the login token and parse the race', () async {
    final backend = FakeBackend();
    final race = await backend.api.fantasyRace(2026, 23, 'dev:tester');
    expect(backend.authHeaders.single, 'Bearer dev:tester');
    expect(race.isReplay, isTrue);
    expect(race.canEdit, isTrue);
    expect(race.drivers.length, 22);
    expect(race.suggested!.cost, 100);
    expect(race.driverByCode('ANT')!.price, 30);
    final saved = await backend.api
        .saveFantasyTeam(2026, 23, 'dev:tester', drivers: race.suggested!.drivers, constructor: race.suggested!.constructor);
    expect(saved.canEdit, isFalse);
    expect(saved.result!.totalPoints, 67);
    expect(saved.result!.drivers.length, 5);
  });
}

