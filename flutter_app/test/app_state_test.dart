// Unit tests for AppState: start-up season, season switching, saved settings
// and the error state when the backend cannot be reached.
import 'package:flutter_test/flutter_test.dart';
import 'package:pole_position/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('opens on the latest season and its last race', () async {
    final s = AppState(FakeBackend().api);
    await s.init();
    expect(s.seasons, [2021, 2022, 2023, 2024, 2025, 2026]);
    expect(s.season, 2026);
    expect(s.round, 23);
    expect(s.race!.event, 'Abu Dhabi Grand Prix');
    expect(s.loading, isFalse);
    expect(s.error, isNull);
  });

  test('a saved default season is used at start-up', () async {
    SharedPreferences.setMockInitialValues({'default_season': 2025});
    final s = AppState(FakeBackend().api);
    await s.init();
    expect(s.season, 2025);
    expect(s.round, 24);
  });

  test('switching season loads its races and selects the last one', () async {
    final s = AppState(FakeBackend().api);
    await s.init();
    var notified = 0;
    s.addListener(() => notified++);
    await s.setSeason(2025);
    expect(s.season, 2025);
    expect(s.races, hasLength(24));
    expect(s.round, 24);
    expect(notified, 1);
    s.setRound(5);
    expect(s.race!.round, 5);
  });

  test('favourites and default season are saved on the device', () async {
    final s = AppState(FakeBackend().api);
    await s.init();
    await s.setFavouriteDriver('NOR');
    await s.setFavouriteTeam('McLaren');
    await s.setDefaultSeason(2025);

    // A new app start reads them back.
    final again = AppState(FakeBackend().api);
    await again.init();
    expect(again.favouriteDriver, 'NOR');
    expect(again.favouriteTeam, 'McLaren');
    expect(again.season, 2025);

    await again.setFavouriteDriver(null);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('favourite_driver'), isNull);
  });

  test('experience level: beginner mode until casual or expert is chosen, saved on the device', () async {
    SharedPreferences.setMockInitialValues({'experience_level': 'unknown'});
    final s = AppState(FakeBackend().api);
    await s.init();
    expect(s.experienceLevel, isNull); // unknown value ignored
    expect(s.beginnerMode, isTrue);
    await s.setExperienceLevel('casual');
    expect(s.beginnerMode, isFalse);
    await s.setExperienceLevel('new');
    expect(s.beginnerMode, isTrue);
    final again = AppState(FakeBackend().api);
    await again.init();
    expect(again.experienceLevel, 'new');
  });

  test('backend down gives an error, retry recovers', () async {
    final backend = FakeBackend(down: true);
    final s = AppState(backend.api);
    await s.init();
    expect(s.error, isNotNull);
    expect(s.seasons, isEmpty);
    expect(s.loading, isFalse);

    backend.down = false;
    await s.init();
    expect(s.error, isNull);
    expect(s.season, 2026);
  });
}
