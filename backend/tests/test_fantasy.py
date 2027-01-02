# Fantasy Mode tests (Feature 2): rules in fantasy.py, login check, and the /fantasy endpoints
# (temporary database copy; logins use the local-only "dev:<name>" tokens).
from datetime import datetime, timedelta, timezone
from itertools import combinations

import pytest
from sqlalchemy import delete

import fantasy


@pytest.fixture(autouse=True)
def dev_login(monkeypatch):
    monkeypatch.setenv("FANTASY_DEV_AUTH", "1")
    monkeypatch.delenv("FIREBASE_PROJECT_ID", raising=False)


def H(name):
    return {"Authorization": f"Bearer dev:{name}"}


# ---------- Rules (fantasy.py) ----------

def test_price_formula():
    assert fantasy.price_for(0, 400) == 5.0
    assert fantasy.price_for(400, 400) == 30.0
    assert fantasy.price_for(200, 400) == 17.5
    assert fantasy.price_for(101, 400) == 11.5          # 5 + 25 * 0.2525 = 11.31 -> nearest 0.5
    assert fantasy.price_for(10, 0) == 5.0              # nobody has points yet


def test_driver_score():
    assert fantasy.driver_score(1, 1, 20)["points"] == 25
    assert fantasy.driver_score(5, 10, 20) == {"finish_points": 10, "places_gained": 5, "points": 15}
    assert fantasy.driver_score(8, 3, 20)["points"] == 4        # lost places cost nothing
    assert fantasy.driver_score(15, 0, 20)["places_gained"] == 5  # pit lane = back of the grid (20)
    assert fantasy.driver_score(None, 5, 20)["points"] == 0     # did not start
    assert fantasy.driver_score(12, None, 20)["points"] == 0


def test_predicted_score():
    assert fantasy.predicted_score(1) == 25
    assert fantasy.predicted_score(3, grid=6) == 18
    assert fantasy.predicted_score(11, grid=11) == 0


def test_suggested_team_is_the_best_within_budget():
    drivers = [{"driver": f"D{i}", "price": p, "predicted_points": pts}
               for i, (p, pts) in enumerate([(30, 25), (25, 18), (20, 15), (15, 12), (12, 10),
                                             (10, 8), (8, 6), (6, 4), (5, 2), (5, 1)])]
    cons = [{"team": "A", "price": 30, "predicted_points": 43}, {"team": "B", "price": 10, "predicted_points": 14}]
    best = fantasy.suggest_team(drivers, cons, budget=100)
    brute = max(
        (sum(d["predicted_points"] for d in c) + k["predicted_points"], k["team"])
        for c in combinations(drivers, 5) for k in cons
        if sum(d["price"] for d in c) + k["price"] <= 100
    )
    assert best["predicted_points"] == brute[0]
    assert best["cost"] <= 100
    assert fantasy.suggest_team(drivers, cons, budget=20) is None   # nothing affordable


def test_reasons():
    assert fantasy.reason_after_qualifying(
        {"qualifying_position": 2, "grid_position": 2, "recent_avg_finish": 1.7, "previous_finish": 1}
    ) == "Qualified P2, strong recent form, won the last race."
    assert fantasy.reason_after_qualifying(
        {"qualifying_position": 4, "grid_position": 19, "recent_avg_finish": None}
    ) == "Qualified P4, starts P19, no races yet this season."
    assert fantasy.reason_before_qualifying({"recent_avg_quali": 3.4, "recent_avg_finish": 12}) == \
        "Recent qualifying around P3, weak recent form."


# ---------- Login ----------

def test_rules_need_no_login(client):
    d = client.get("/fantasy/rules").json()
    assert d["budget"] == 100 and d["team_drivers"] == 5 and d["seasons"] == [2026]


def test_login_required(client, monkeypatch):
    assert client.get("/fantasy/2026").status_code == 401
    assert client.get("/fantasy/2026", headers={"Authorization": "Basic x"}).status_code == 401
    # Dev tokens are refused unless FANTASY_DEV_AUTH=1; without a Firebase project login is "not set up"
    monkeypatch.delenv("FANTASY_DEV_AUTH")
    assert client.get("/fantasy/2026", headers=H("x")).status_code == 503


def test_firebase_token_check(client, monkeypatch):
    import google.oauth2.id_token as id_token
    monkeypatch.delenv("FANTASY_DEV_AUTH")
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "test-project")
    seen = {}

    def fake_verify(token, request, audience):
        seen["audience"] = audience
        if token != "good-token":
            raise ValueError("bad signature")
        return {"sub": "firebase-uid-1", "email": "player@example.com"}

    monkeypatch.setattr(id_token, "verify_firebase_token", fake_verify)
    r = client.get("/fantasy/me", headers={"Authorization": "Bearer good-token"})
    assert r.status_code == 200 and r.json() == {"uid": "firebase-uid-1", "email": "player@example.com"}
    assert seen["audience"] == "test-project"
    assert client.get("/fantasy/me", headers={"Authorization": "Bearer forged"}).status_code == 401


# ---------- Market (prices, predicted points, suggested team) ----------

def test_market_prices_and_predictions(client):
    m = client.get("/fantasy/2026/23", headers=H("market")).json()
    assert m["mode"] == "replay" and m["prediction_stage"] == "after_qualifying" and m["status"] == "open"
    assert len(m["drivers"]) == 22 and len(m["constructors"]) == 11
    assert all(5 <= d["price"] <= 30 and d["price"] * 2 == int(d["price"] * 2) for d in m["drivers"])
    # Price basis = points before the race = standings after round 22
    standings = {r["driver"]: r["points"] for r in client.get("/standings/drivers/2026?after_round=22").json()["standings"]}
    ant = next(d for d in m["drivers"] if d["driver"] == "ANT")
    assert ant["points_before"] == standings["ANT"] == max(standings.values()) and ant["price"] == 30
    # Predicted points follow the predicted places; constructors = both drivers
    places = sorted(d["predicted_place"] for d in m["drivers"])
    assert places == list(range(1, 23))
    merc = next(c for c in m["constructors"] if c["team"] == "Mercedes")
    by = {d["driver"]: d for d in m["drivers"]}
    assert merc["predicted_points"] == sum(by[c]["predicted_points"] for c in merc["drivers"])
    assert all(d["reason"].endswith(".") for d in m["drivers"])
    s = m["suggested_team"]
    assert len(s["drivers"]) == 5 and s["cost"] <= 100
    # No results before the team is saved
    assert m["team"] is None and m["result"] is None and "finish" not in str(m["drivers"])


def test_round_one_prices_use_last_season(client):
    m = client.get("/fantasy/2026/1", headers=H("market")).json()
    top = max(m["drivers"], key=lambda d: d["points_before"])
    assert top["driver"] == "NOR" and top["points_before"] == 394 and top["price"] == 30   # 2025 champion (GP points)


def test_unavailable_races(client):
    assert client.get("/fantasy/2025/1", headers=H("x")).status_code == 404   # training season
    assert client.get("/fantasy/2026/30", headers=H("x")).status_code == 404


# ---------- Saving teams ----------

def test_team_validation(client):
    m = client.get("/fantasy/2026/10", headers=H("val")).json()
    cheap = sorted(m["drivers"], key=lambda d: d["price"])
    codes = [d["driver"] for d in cheap[:5]]
    url = "/fantasy/2026/10/team"
    assert client.put(url, headers=H("val"), json={"drivers": codes[:4], "constructor": "Haas F1 Team"}).status_code == 422
    assert client.put(url, headers=H("val"), json={"drivers": codes[:4] + codes[:1], "constructor": "Haas F1 Team"}).status_code == 400
    assert client.put(url, headers=H("val"), json={"drivers": codes[:4] + ["XXX"], "constructor": "Haas F1 Team"}).status_code == 400
    assert client.put(url, headers=H("val"), json={"drivers": codes, "constructor": "Not A Team"}).status_code == 400
    dear = [d["driver"] for d in cheap[-5:]]
    r = client.put(url, headers=H("val"), json={"drivers": dear, "constructor": m["constructors"][0]["team"]})
    assert r.status_code == 400 and "budget" in r.json()["detail"]
    # Nothing was saved
    assert client.get("/fantasy/2026/10", headers=H("val")).json()["team"] is None


def test_replay_team_locks_and_is_scored(client, main_module):
    m = client.get("/fantasy/2026/23", headers=H("replay")).json()
    s = m["suggested_team"]
    r = client.put("/fantasy/2026/23/team", headers=H("replay"),
                   json={"drivers": [c.lower() for c in s["drivers"]], "constructor": s["constructor"].upper()})
    assert r.status_code == 200
    d = r.json()
    assert d["status"] == "scored" and d["team"]["locked"] and d["team"]["drivers"] == s["drivers"]

    # Score = recalculated by hand from the race results
    race = main_module.raw_df[(main_module.raw_df["season"] == 2026) & (main_module.raw_df["round"] == 23)]
    def pts(row):
        if row.race_position != row.race_position:      # NaN = did not start
            return 0
        grid = len(race) if row.grid_position == 0 else row.grid_position
        return fantasy.FINISH_POINTS.get(int(row.race_position), 0) + max(0, int(grid) - int(row.race_position))
    by = {row.driver: pts(row) for row in race.itertuples()}
    cons = sum(pts(row) for row in race.itertuples() if row.team == s["constructor"])
    assert d["result"]["driver_points"] == sum(by[c] for c in s["drivers"])
    assert d["result"]["constructor_points"] == cons
    assert d["result"]["total_points"] == d["result"]["suggested_points"]   # picked the suggested team

    # Locked: a second save is refused; another user is not affected
    again = client.put("/fantasy/2026/23/team", headers=H("replay"), json={"drivers": s["drivers"], "constructor": s["constructor"]})
    assert again.status_code == 409
    assert client.get("/fantasy/2026/23", headers=H("someone_else")).json()["status"] == "open"

    season = client.get("/fantasy/2026", headers=H("replay")).json()
    row = next(x for x in season["races"] if x["round"] == 23)
    assert row["status"] == "scored" and row["points"] == d["result"]["total_points"]
    assert season["summary"] == {"races_scored": 1, "total_points": row["points"], "suggested_total_points": row["suggested_points"]}
    assert len(season["races"]) == 23


# ---------- One team through the season (carried over, free changes) ----------

def save(client, user, round_number, drivers, constructor):
    r = client.put(f"/fantasy/2026/{round_number}/team", headers=H(user),
                   json={"drivers": drivers, "constructor": constructor})
    assert r.status_code == 200, r.text
    return r.json()


def test_team_is_carried_over_from_the_closest_earlier_race(client):
    first = client.get("/fantasy/2026/10", headers=H("carry")).json()
    assert first["carried_team"] is None                       # nothing saved yet: start empty
    s10 = first["suggested_team"]
    save(client, "carry", 10, s10["drivers"], s10["constructor"])
    s12 = client.get("/fantasy/2026/12", headers=H("carry")).json()["suggested_team"]
    save(client, "carry", 12, s12["drivers"], s12["constructor"])

    d11 = client.get("/fantasy/2026/11", headers=H("carry")).json()
    assert d11["status"] == "open" and d11["team"] is None     # carrying over saves nothing
    assert d11["carried_team"]["from_round"] == 10             # not the later round 12
    assert d11["carried_team"]["drivers"] == s10["drivers"] and d11["carried_team"]["constructor"] == s10["constructor"]
    assert client.get("/fantasy/2026/13", headers=H("carry")).json()["carried_team"]["from_round"] == 12
    assert client.get("/fantasy/2026/9", headers=H("carry")).json()["carried_team"] is None
    assert client.get("/fantasy/2026/12", headers=H("carry")).json()["carried_team"] is None  # has its own team
    assert client.get("/fantasy/2026/13", headers=H("carry_other")).json()["carried_team"] is None

    season = client.get("/fantasy/2026", headers=H("carry")).json()
    assert season["current_team"]["round"] == 12 and season["current_team"]["drivers"] == s12["drivers"]
    assert season["next_round"] == 13


def test_carried_team_uses_this_races_prices_and_drops_drivers_not_racing(client, main_module):
    # A cheap early team with a driver who does not race in a later round
    races = {n: main_module.fantasy_market(2026, n) for n in range(1, 24)}
    codes = {n: {d["driver"] for d in m["drivers"]} for n, m in races.items()}
    a, b, gone = next((a, b, sorted(codes[a] - codes[b])[0]) for a in races for b in races
                      if b > a and codes[a] - codes[b])
    m = races[a]
    cheap = [d["driver"] for d in sorted(m["drivers"], key=lambda d: d["price"]) if d["driver"] != gone][:4]
    cons = min(m["constructors"], key=lambda c: c["price"])["team"]
    save(client, "swap", a, [gone] + cheap, cons)
    c = client.get(f"/fantasy/2026/{b}", headers=H("swap")).json()["carried_team"]
    assert gone in c["not_racing"] and gone not in c["drivers"]
    price = {d["driver"]: d["price"] for d in races[b]["drivers"]}
    cprice = {x["team"]: x["price"] for x in races[b]["constructors"]}
    assert c["cost"] == pytest.approx(sum(price[d] for d in c["drivers"]) + cprice[cons])


def test_new_user_starts_at_round_1(client):
    season = client.get("/fantasy/2026", headers=H("brand_new")).json()
    assert season["current_team"] is None and season["next_round"] == 1


# ---------- Live race (locks at the start time) ----------

@pytest.fixture
def live_round_24(main_module):
    """A scheduled 2026 round 24 that is not in the database yet, starting tomorrow."""
    start = datetime.now(timezone.utc) + timedelta(days=1)
    with main_module.SessionLocal() as s:
        s.add(main_module.RaceSchedule(season=2026, round=24, event="Test Grand Prix", start_time=start))
        s.commit()
    main_module.fantasy_market.cache_clear()
    yield start
    with main_module.SessionLocal() as s:
        s.execute(delete(main_module.RaceSchedule).where(main_module.RaceSchedule.season == 2026,
                                                          main_module.RaceSchedule.round == 24))
        s.commit()
    main_module.fantasy_market.cache_clear()


def test_live_race_can_be_changed_until_the_start(client, main_module, monkeypatch, live_round_24):
    season = client.get("/fantasy/2026", headers=H("live")).json()
    live = season["races"][-1]
    assert live["round"] == 24 and live["mode"] == "live" and live["status"] == "open"

    m = client.get("/fantasy/2026/24", headers=H("live")).json()
    assert m["mode"] == "live" and m["prediction_stage"] == "before_qualifying" and m["open"]
    # Before qualifying the grid is unknown, so predicted points have no places gained
    assert sorted(d["predicted_points"] for d in m["drivers"])[-1] == 25
    s = m["suggested_team"]
    url = "/fantasy/2026/24/team"
    assert client.put(url, headers=H("live"), json={"drivers": s["drivers"], "constructor": s["constructor"]}).json()["status"] == "saved"
    cheap = [d["driver"] for d in sorted(m["drivers"], key=lambda d: d["price"])[:5]]
    changed = client.put(url, headers=H("live"), json={"drivers": cheap, "constructor": s["constructor"]}).json()
    assert changed["status"] == "saved" and changed["team"]["drivers"] == cheap and not changed["team"]["locked"]

    # After the start: locked, no result yet; users without a team missed the race
    monkeypatch.setattr(main_module, "now_utc", lambda: live_round_24 + timedelta(minutes=1))
    assert client.put(url, headers=H("live"), json={"drivers": s["drivers"], "constructor": s["constructor"]}).status_code == 409
    after = client.get("/fantasy/2026/24", headers=H("live")).json()
    assert after["status"] == "locked" and after["result"] is None and not after["open"]
    assert client.get("/fantasy/2026/24", headers=H("late")).json()["status"] == "missed"
    assert client.put(url, headers=H("late"), json={"drivers": cheap, "constructor": s["constructor"]}).status_code == 409
