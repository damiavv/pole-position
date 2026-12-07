# Unit tests for build_features (backend/features.py): cleaning rules and leakage.
import numpy as np
import pandas as pd
import pytest

from features import build_features

COLUMNS = ["season", "round", "event", "driver", "driver_name", "team", "grid_position",
           "race_position", "race_points", "winner", "podium", "qualifying_position"]


def row(season, rnd, driver, team, grid, pos, pts, quali):
    return [season, rnd, f"Race {rnd}", driver, driver, team, grid, pos, pts,
            int(pos == 1), int(pos <= 3), quali]


@pytest.fixture
def small():
    """Two teams, two rounds in one season, plus round 1 of the next season."""
    return pd.DataFrame([
        row(2030, 1, "AAA", "Team X", 1, 1, 25, 1),
        row(2030, 1, "BBB", "Team X", 0, 2, 18, 3),   # pit-lane start
        row(2030, 1, "CCC", "Team Y", 2, 3, 15, 2),
        row(2030, 2, "AAA", "Team X", 2, 3, 15, 2),
        row(2030, 2, "BBB", "Team X", 1, 1, 25, 1),
        row(2030, 2, "CCC", "Team Y", 3, 2, 18, 3),
        row(2031, 1, "AAA", "Team X", 1, 1, 25, 1),
    ], columns=COLUMNS)


def get(f, season, rnd, driver):
    return f[(f.season == season) & (f["round"] == rnd) & (f.driver == driver)].iloc[0]


def test_pit_lane_start_moves_to_back_of_grid(small):
    f = build_features(small)
    assert get(f, 2030, 1, "BBB").grid_position == 3       # 3 drivers in that race
    assert get(f, 2030, 1, "AAA").grid_position == 1       # other grids unchanged


def test_first_race_has_no_history(small):
    f = build_features(small)
    first = f[(f.season == 2030) & (f["round"] == 1)]
    assert (first.driver_points_before == 0).all()
    assert (first.constructor_points_before == 0).all()
    assert first.previous_finish.isna().all()
    assert first.recent_avg_finish.isna().all()
    assert (first.no_previous_finish == 1).all() and (first.no_recent_history == 1).all()


def test_no_teammate_points_from_the_same_race(small):
    # The bug fixed in the ML phase: BBB must not get AAA's 25 points from round 1
    f = build_features(small)
    assert get(f, 2030, 1, "BBB").constructor_points_before == 0
    assert get(f, 2030, 2, "AAA").constructor_points_before == 43   # 25 + 18, round 1 only
    assert get(f, 2030, 2, "BBB").constructor_points_before == 43
    assert get(f, 2030, 2, "CCC").constructor_points_before == 15


def test_points_and_form_use_earlier_races_only(small):
    f = build_features(small)
    a2 = get(f, 2030, 2, "AAA")
    assert a2.driver_points_before == 25        # not 40 (would include round 2)
    assert a2.previous_finish == 1
    assert a2.recent_avg_finish == 1
    assert a2.no_previous_finish == 0


def test_history_resets_every_season(small):
    f = build_features(small)
    a = get(f, 2031, 1, "AAA")
    assert a.driver_points_before == 0          # 2030 points are not carried over
    assert a.constructor_points_before == 0
    assert np.isnan(a.previous_finish)


def test_input_is_not_changed(small):
    before = small.copy()
    build_features(small)
    pd.testing.assert_frame_equal(small, before)


def test_recent_average_uses_last_three_races():
    rows = [row(2030, r, "AAA", "Team X", 1, pos, 0, 1) for r, pos in enumerate([1, 2, 3, 10, 5], start=1)]
    f = build_features(pd.DataFrame(rows, columns=COLUMNS))
    assert get(f, 2030, 4, "AAA").recent_avg_finish == pytest.approx((1 + 2 + 3) / 3)
    assert get(f, 2030, 5, "AAA").recent_avg_finish == pytest.approx((2 + 3 + 10) / 3)


# ---- Real data (2021-2026) ----

@pytest.fixture(scope="module")
def real():
    from conftest import ROOT_DIR
    h = pd.read_csv(ROOT_DIR / "data" / "f1_historical_results_2021_2025.csv")
    n = pd.read_csv(ROOT_DIR / "data" / "f1_results_2026.csv")
    raw = pd.concat([h, n], ignore_index=True)
    return raw, build_features(raw)


def test_real_data_row_count_kept(real):
    raw, f = real
    assert len(f) == len(raw) == 2784


def test_real_data_bottas_2021_round_1(real):
    # Leakage example from the ML report: Bottas was given Hamilton's 25 points before the fix
    _, f = real
    assert get(f, 2021, 1, "BOT").constructor_points_before == 0


def test_real_data_driver_points_are_earlier_races_only(real):
    _, f = real
    expected = (f.groupby(["season", "driver"])["race_points"].cumsum() - f["race_points"])
    assert np.allclose(f["driver_points_before"], expected)


def test_real_data_every_season_starts_from_zero(real):
    _, f = real
    first_rounds = f[f["round"] == 1]
    assert (first_rounds.driver_points_before == 0).all()
    assert (first_rounds.constructor_points_before == 0).all()
    assert first_rounds.previous_finish.isna().all()


def test_real_data_no_pit_lane_zeros_left(real):
    # Grid 0 (pit lane) must be gone. A few non-starters have no grid at all (NaN);
    # those are filled with the training median at prediction time.
    raw, f = real
    assert (f.grid_position.dropna() > 0).all()
    assert f.grid_position.isna().sum() == raw.grid_position.isna().sum() == 3
