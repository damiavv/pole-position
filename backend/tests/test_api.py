# API tests for backend/main.py (FastAPI TestClient, temporary database copy).
import pytest
from sqlalchemy import func, select

UPCOMING_ROUND_2026 = 24          # 2026 has 23 races in the data, so round 24 is "upcoming"


def entries(*codes_teams):
    return [{"driver": c, "driver_name": c, "team": t, "qualifying_position": i}
            for i, (c, t) in enumerate(codes_teams, start=1)]


def count_predictions(main):
    with main.SessionLocal() as s:
        return s.scalar(select(func.count()).select_from(main.Prediction))


# ---------- Health, seasons, races, results ----------

def test_health(client):
    d = client.get("/").json()
    assert d["status"] == "ok"
    assert d["winner_model"] == "Gradient Boosting" and d["podium_model"] == "Logistic Regression"
    assert d["rows"] == 2784 and len(d["features"]) == 8


def test_seasons(client):
    assert client.get("/seasons").json()["seasons"] == [2021, 2022, 2023, 2024, 2025, 2026]


def test_races(client):
    races = client.get("/seasons/2026/races").json()["races"]
    assert len(races) == 23
    assert races[0] == {"round": 1, "event": "Australian Grand Prix"}
    assert client.get("/seasons/2030/races").status_code == 404


def test_results(client):
    d = client.get("/results/2025/24").json()
    assert d["event"] == "Abu Dhabi Grand Prix"
    assert d["results"][0]["driver"] == "VER" and d["results"][0]["position"] == 1
    assert len(d["results"]) == 20
    assert client.get("/results/2025/99").status_code == 404


# ---------- Statistics ----------

def test_driver_standings(client):
    d = client.get("/standings/drivers/2025").json()
    top = d["standings"][0]
    assert (top["driver"], top["points"], top["wins"]) == ("NOR", 394.0, 7)
    assert "Sprint" in d["note"]
    after10 = client.get("/standings/drivers/2025?after_round=10").json()["standings"][0]
    assert (after10["driver"], after10["points"]) == ("PIA", 184.0)
    # Antonelli has two name spellings in the data but must appear once
    codes = [r["driver"] for r in d["standings"]]
    assert codes.count("ANT") == 1


def test_team_standings(client):
    d = client.get("/standings/teams/2025").json()
    assert d["standings"][0]["team"] == "McLaren" and d["standings"][0]["points"] == 775.0
    assert client.get("/standings/teams/2030").status_code == 404


def test_compare(client):
    d = client.get("/compare/drivers/2025?drivers=NOR,PIA").json()
    assert [x["driver"] for x in d["drivers"]] == ["NOR", "PIA"]
    h = d["head_to_head"]
    assert h["NOR"] + h["PIA"] <= h["races_compared"]
    assert d["drivers"][0]["rounds"][-1]["cumulative_points"] == d["drivers"][0]["summary"]["points"]
    assert client.get("/compare/drivers/2025?drivers=NOR").status_code == 400
    assert client.get("/compare/drivers/2025?drivers=NOR,XXX").status_code == 404


def test_driver_details(client):
    d = client.get("/drivers/PER?season=2021").json()
    s2021 = next(s for s in d["seasons"] if s["season"] == 2021)
    assert s2021["avg_grid"] == pytest.approx(8.05, abs=0.01)    # pit-lane starts count as back of grid
    assert d["selected_season"] == 2021 and len(d["rounds"]) == 22
    assert client.get("/drivers/XXX").status_code == 404


def test_team_details_and_lineage(client):
    d = client.get("/teams/mclaren?season=2025").json()          # case-insensitive
    assert d["team"] == "McLaren"
    audi = client.get("/teams/Audi").json()
    assert "Kick Sauber" in audi["related_names"]
    assert client.get("/teams/Unknown%20Team").status_code == 404


# ---------- Predictions ----------

@pytest.mark.parametrize("season,rnd,unseen", [(2025, 24, False), (2026, 1, True)])
def test_predict_race(client, season, rnd, unseen):
    d = client.get(f"/predict/{season}/{rnd}").json()
    drivers = d["drivers"]
    assert d["unseen_season"] is unseen
    assert sum(x["winner_chance"] for x in drivers) == pytest.approx(1, abs=0.01)
    assert all(0 <= x["podium_chance"] <= 1 for x in drivers)
    chances = [x["winner_chance"] for x in drivers]
    assert chances == sorted(chances, reverse=True)
    assert [x["rank"] for x in drivers] == list(range(1, len(drivers) + 1))
    assert set(drivers[0]["inputs"]) >= {"grid_position", "qualifying_position", "recent_avg_finish"}


def test_predict_known_value(client):
    # Value checked in the backend phase (Step 10)
    top = client.get("/predict/2025/24").json()["drivers"][0]
    assert top["driver"] == "VER" and top["winner_chance"] == pytest.approx(0.4295, abs=1e-4)


def test_predict_unknown_race(client):
    assert client.get("/predict/2025/99").status_code == 404


def test_model_info(client):
    d = client.get("/model/info").json()
    assert d["trained_seasons"] == [2021, 2022, 2023, 2024, 2025]
    assert d["feature_importance_order"]["winner"][0] == "qualifying_position"
    assert {r["correct"] for r in d["test_2025"]["winner"]} >= {"13 / 24", "16 / 24"}


# ---------- Upcoming race (POST) ----------

def test_upcoming_rejects_existing_race(client):
    body = {"season": 2026, "round": 23, "event": "x", "entries": entries(("ANT", "Mercedes"), ("VER", "Red Bull Racing"))}
    assert client.post("/predict/upcoming?save=false", json=body).status_code == 409


def test_upcoming_needs_earlier_rounds(client):
    body = {"season": 2026, "round": 26, "event": "x", "entries": entries(("ANT", "Mercedes"), ("VER", "Red Bull Racing"))}
    r = client.post("/predict/upcoming?save=false", json=body)
    assert r.status_code == 400 and "24" in r.json()["detail"]


def test_upcoming_rejects_duplicate_driver(client):
    body = {"season": 2026, "round": UPCOMING_ROUND_2026, "event": "x",
            "entries": entries(("ANT", "Mercedes"), ("ANT", "Mercedes"))}
    assert client.post("/predict/upcoming?save=false", json=body).status_code == 400


@pytest.mark.parametrize("bad_entries", [
    [{"driver": "ANT", "driver_name": "A", "team": "Mercedes", "qualifying_position": 1}],          # fewer than 2
    [{"driver": "ANTO", "driver_name": "A", "team": "Mercedes", "qualifying_position": 1},
     {"driver": "VER", "driver_name": "V", "team": "Red Bull Racing", "qualifying_position": 2}],   # 4-letter code
    [{"driver": "ANT", "driver_name": "A", "team": "Mercedes", "qualifying_position": 0},
     {"driver": "VER", "driver_name": "V", "team": "Red Bull Racing", "qualifying_position": 2}],   # position 0
])
def test_upcoming_invalid_body(client, bad_entries):
    body = {"season": 2026, "round": UPCOMING_ROUND_2026, "event": "x", "entries": bad_entries}
    assert client.post("/predict/upcoming?save=false", json=body).status_code == 422


def test_upcoming_what_if_is_not_saved(client, main_module):
    before = count_predictions(main_module)
    body = {"season": 2026, "round": UPCOMING_ROUND_2026, "event": "What-if race",
            "entries": entries(("ANT", "Mercedes"), ("VER", "Red Bull Racing"), ("NOR", "McLaren"))}
    d = client.post("/predict/upcoming?save=false", json=body).json()
    assert d["saved_prediction"] is None
    assert count_predictions(main_module) == before


def test_upcoming_matches_prediction_from_data(client, main_module, monkeypatch):
    """Hide 2025 round 24, send its real qualifying, and expect the same prediction as GET (Step 10 check)."""
    real = client.get("/predict/2025/24").json()["drivers"]
    raw = main_module.raw_df
    monkeypatch.setattr(main_module, "raw_df", raw[~((raw.season == 2025) & (raw["round"] == 24))])
    body = {"season": 2025, "round": 24, "event": "Abu Dhabi Grand Prix", "entries": [
        {"driver": d["driver"], "driver_name": d["driver_name"], "team": d["team"],
         "qualifying_position": d["qualifying_position"], "grid_position": d["grid_position"]}
        for d in real
    ]}
    sent = client.post("/predict/upcoming?save=false", json=body).json()["drivers"]
    assert [(d["driver"], d["winner_chance"], d["podium_chance"]) for d in sent] == \
           [(d["driver"], d["winner_chance"], d["podium_chance"]) for d in real]


# ---------- Saved predictions and history (Step 14 / Step 0.3) ----------

def test_history_2026_backfilled(client):
    d = client.get("/predictions/history/2026").json()
    assert d["unseen_season"] is True
    finished = [r for r in d["races"] if r["result"] is not None]
    assert len(finished) == 23
    assert all(r["source"] == "backfilled" and r["unseen_season"] for r in finished)
    s = d["summary"]
    assert (s["winner_correct"], s["podium_hits"], s["podium_possible"]) == (14, 43, 69)


def test_history_training_season_is_empty(client):
    d = client.get("/predictions/history/2025").json()
    assert d["races"] == [] and d["unseen_season"] is False


def test_backfilled_predictions_use_pre_race_data_only(client, main_module):
    # A prediction made from pre-race data must equal the one from the full data (no leakage)
    for rnd in (1, 12, 23):
        pre = main_module.rank_drivers(main_module.pre_race_features(2026, rnd))
        full = client.get(f"/predict/2026/{rnd}").json()["drivers"]
        assert [(d["driver"], d["winner_chance"]) for d in pre] == [(d["driver"], d["winner_chance"]) for d in full]


def test_saving_missing_predictions_twice_adds_nothing(main_module):
    before = count_predictions(main_module)
    main_module.save_missing_predictions()
    assert count_predictions(main_module) == before


def test_upcoming_is_saved_before_the_race(client, main_module):
    """Runs last among the history tests: it adds a saved prediction to the temporary database."""
    before = count_predictions(main_module)
    body = {"season": 2026, "round": UPCOMING_ROUND_2026, "event": "Test Grand Prix",
            "entries": entries(("ANT", "Mercedes"), ("VER", "Red Bull Racing"), ("NOR", "McLaren"))}
    d = client.post("/predict/upcoming", json=body).json()
    assert d["saved_prediction"]["id"] is not None
    assert count_predictions(main_module) == before + 1

    h = client.get("/predictions/history/2026").json()
    r24 = next(r for r in h["races"] if r["round"] == UPCOMING_ROUND_2026)
    assert r24["source"] == "before_race" and r24["result"] is None
    assert h["summary"]["races_with_result"] == 23        # not counted until the race has a result


# ---------- CORS ----------

def test_cors_allows_the_app(client):
    r = client.get("/seasons", headers={"Origin": "http://localhost:5000"})
    assert r.headers.get("access-control-allow-origin") == "*"
    pre = client.options("/predict/upcoming", headers={
        "Origin": "http://localhost:5000", "Access-Control-Request-Method": "POST"})
    assert pre.status_code == 200 and "POST" in pre.headers.get("access-control-allow-methods", "")


# ---------- Feature 1: qualifying prediction (before qualifying) ----------

def lineup(*codes_teams):
    return [{"driver": c, "driver_name": c, "team": t} for c, t in codes_teams]


def test_health_lists_qualifying_models(client):
    d = client.get("/").json()
    assert d["pole_model"] == "Logistic Regression" and d["top10_model"] == "Logistic Regression"


@pytest.mark.parametrize("season,rnd,unseen", [(2025, 24, False), (2026, 3, True)])
def test_qualifying_prediction(client, season, rnd, unseen):
    d = client.get(f"/predict/qualifying/{season}/{rnd}").json()
    drivers = d["drivers"]
    assert d["unseen_season"] is unseen
    assert sum(x["pole_chance"] for x in drivers) == pytest.approx(1, abs=0.01)
    assert all(0 <= x["top10_chance"] <= 1 for x in drivers)
    assert sum(x["top10_chance"] for x in drivers) <= 10.01
    chances = [x["pole_chance"] for x in drivers]
    assert chances == sorted(chances, reverse=True)
    assert set(drivers[0]["inputs"]) >= {"previous_quali", "recent_avg_quali", "circuit_avg_quali"}


def test_qualifying_matches_the_notebook(client):
    # ml/qualifying_models.ipynb, 2026 race by race: Japanese GP top pick ANT, 17.5%, took pole
    top = client.get("/predict/qualifying/2026/3").json()["drivers"][0]
    assert top["driver"] == "ANT" and top["pole_chance"] == pytest.approx(0.175, abs=5e-4)
    assert top["actual_qualifying_position"] == 1


def test_qualifying_ignores_the_same_session(client, main_module, monkeypatch):
    """Changing the race's own qualifying and race results must not change its qualifying prediction."""
    before = client.get("/predict/qualifying/2026/23").json()["drivers"]
    raw = main_module.raw_df.copy()
    race = (raw.season == 2026) & (raw["round"] == 23)
    raw.loc[race, "qualifying_position"] = raw.loc[race, "qualifying_position"].values[::-1]
    raw.loc[race, "race_position"] = raw.loc[race, "race_position"].values[::-1]
    monkeypatch.setattr(main_module, "quali_features_df", main_module.build_quali_features(raw))
    after = client.get("/predict/qualifying/2026/23").json()["drivers"]
    assert [(d["driver"], d["pole_chance"], d["top10_chance"]) for d in after] == \
           [(d["driver"], d["pole_chance"], d["top10_chance"]) for d in before]


def test_qualifying_unknown_race(client):
    assert client.get("/predict/qualifying/2026/99").status_code == 404


def test_upcoming_qualifying_matches_prediction_from_data(client, main_module, monkeypatch):
    """Hide 2026 round 23 and send only its line-up: same prediction as GET (nothing from the race is needed)."""
    real = client.get("/predict/qualifying/2026/23").json()["drivers"]
    raw = main_module.raw_df
    monkeypatch.setattr(main_module, "raw_df", raw[~((raw.season == 2026) & (raw["round"] == 23))])
    body = {"season": 2026, "round": 23, "event": "Abu Dhabi Grand Prix",
            "entries": [{"driver": d["driver"], "driver_name": d["driver_name"], "team": d["team"]} for d in real]}
    sent = client.post("/predict/qualifying/upcoming", json=body).json()["drivers"]
    assert [(d["driver"], d["pole_chance"], d["top10_chance"]) for d in sent] == \
           [(d["driver"], d["pole_chance"], d["top10_chance"]) for d in real]
    assert all(d["actual_qualifying_position"] is None for d in sent)


def test_upcoming_qualifying_is_not_saved(client, main_module):
    before = count_predictions(main_module)
    body = {"season": 2026, "round": UPCOMING_ROUND_2026, "event": "Abu Dhabi Grand Prix",
            "entries": lineup(("ANT", "Mercedes"), ("VER", "Red Bull Racing"), ("NOR", "McLaren"))}
    r = client.post("/predict/qualifying/upcoming", json=body)
    assert r.status_code == 200 and len(r.json()["drivers"]) == 3
    assert count_predictions(main_module) == before


@pytest.mark.parametrize("body,status", [
    ({"season": 2026, "round": 23, "event": "x", "entries": lineup(("ANT", "Mercedes"), ("VER", "Red Bull Racing"))}, 409),
    ({"season": 2026, "round": 26, "event": "x", "entries": lineup(("ANT", "Mercedes"), ("VER", "Red Bull Racing"))}, 400),
    ({"season": 2026, "round": 24, "event": "x", "entries": lineup(("ANT", "Mercedes"), ("ANT", "Mercedes"))}, 400),
    ({"season": 2026, "round": 24, "event": "x", "entries": lineup(("ANT", "Mercedes"))}, 422),
])
def test_upcoming_qualifying_errors(client, body, status):
    assert client.post("/predict/qualifying/upcoming", json=body).status_code == status


def test_model_info_has_qualifying(client):
    q = client.get("/model/info").json()["qualifying"]
    assert q["pole_model"] == "Logistic Regression" and len(q["features"]) == 10
    assert {r["correct"] for r in q["test_2025"]["pole"]} == {"5 / 24", "4 / 24"}
    assert {r["correct"] for r in q["test_2026_unseen"]["top10"]} == {"192 / 230", "186 / 230"}
