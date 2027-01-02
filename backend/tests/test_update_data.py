# Automatic data updates (update_data.py): new races, predictions after qualifying, corrections,
# bad data, and the API reloading its data without a restart.
# The downloads are replaced by the real 2026 rounds 22 and 23 taken from the database, and everything
# runs in its own process on its own database copy, so the other tests are not affected.
import json
import os
import shutil
import sqlite3
import subprocess
import sys
from datetime import datetime, timedelta, timezone

import pytest
from conftest import BACKEND_DIR, REAL_DB

SETUP = """
import json, sys
from datetime import datetime, timedelta, timezone
import pandas as pd
import update_data as u
import main
from fastapi.testclient import TestClient

T = datetime(2026, 11, 29, 16, tzinfo=timezone.utc)                # race start of round 22
CALENDAR = {2026: [(r, f"Race {r}", T - timedelta(days=7 * (22 - r)), T - timedelta(days=7 * (22 - r), hours=22))
                   for r in range(1, 22)]
            + [(22, "Qatar Grand Prix", T, T - timedelta(hours=22)),
               (23, "Abu Dhabi Grand Prix", T + timedelta(days=7), T + timedelta(days=7) - timedelta(hours=22))]}
REAL = pd.read_json(ROWS)
CALLS = []

def fake_download(season, rnd, kind):
    CALLS.append((rnd, kind))
    d = REAL[REAL["round"] == rnd]
    if kind == "Q":
        return pd.DataFrame({"Abbreviation": d["driver"], "FullName": d["driver_name"],
                             "TeamName": d["team"], "Position": d["qualifying_position"]})
    return pd.DataFrame({"Abbreviation": d["driver"], "FullName": d["driver_name"],
                         "TeamName": d["team"].replace({"Red Bull Racing": "Red Bull"}),
                         "GridPosition": d["grid_position"], "Position": d["race_position"], "Points": d["race_points"]})

u.download = fake_download
u.calendar = lambda season: CALENDAR.get(season, [])
main.REFRESH_SECONDS = 0
api = TestClient(main.app)
rows = lambda: api.get("/").json()["rows"]
out = {}
"""


@pytest.fixture
def run(tmp_path):
    db = tmp_path / "update.db"
    shutil.copy(REAL_DB, db)
    con = sqlite3.connect(db)
    con.row_factory = sqlite3.Row
    real = [dict(r) for r in con.execute("select * from race_results where season=2026 and round>=22 order by id")]
    con.execute("delete from race_results where season=2026 and round>=22")
    con.execute("delete from prediction_entries where prediction_id in (select id from predictions where round>=22)")
    con.execute("delete from predictions where round>=22")
    con.commit()
    con.close()
    rows_file = tmp_path / "rows.json"
    rows_file.write_text(json.dumps(real), encoding="utf-8")

    def run(code):
        script = f"ROWS = {str(rows_file)!r}\n" + SETUP + code + "\nprint('OUT' + json.dumps(out))"
        env = dict(os.environ, DATABASE_URL=f"sqlite:///{db.as_posix()}", PYTHONIOENCODING="utf-8")
        p = subprocess.run([sys.executable, "-c", script], cwd=BACKEND_DIR, env=env,
                           capture_output=True, text=True, encoding="utf-8", timeout=120)
        assert p.returncode == 0, p.stderr[-2000:]
        return json.loads(p.stdout.split("OUT")[-1])

    run.real = real
    return run


def test_weekend_runs_by_itself_and_api_reloads(run):
    out = run("""
before = rows()
u.run(T - timedelta(hours=40), load_calendar=True)                 # before qualifying
d = api.get("/upcoming").json(); out["before"] = [d["race"]["round"], d["stage"], d["race_prediction"]]
u.run(T - timedelta(hours=21, minutes=30))                         # qualifying still running
out["during"] = api.get("/upcoming").json()["stage"]
u.run(T - timedelta(hours=10)); u.run(T - timedelta(hours=9))      # after qualifying (twice: one prediction)
d = api.get("/upcoming").json(); out["after"] = [d["stage"], d["race_prediction"]["drivers"][0]["driver"]]
h = [r for r in api.get("/predictions/history/2026").json()["races"] if r["round"] == 22][0]
out["history"] = [h["source"], h["result"], h["times_predicted"]]
u.run(T + timedelta(hours=1)); out["racing"] = rows() - before     # race still running
u.run(T + timedelta(hours=4)); out["stored"] = rows() - before     # finished
u.run(T + timedelta(hours=5)); out["again"] = rows() - before      # nothing is stored twice
h = [r for r in api.get("/predictions/history/2026").json()["races"] if r["round"] == 22][0]
out["result"] = [h["source"], h["result"]["actual_winner"], h["times_predicted"]]
out["next"] = api.get("/upcoming").json()["race"]["round"]
d = main.raw_df[(main.raw_df.season == 2026) & (main.raw_df["round"] == 22)]
out["rows"] = json.loads(d.to_json(orient="records"))
""")
    assert out["before"] == [22, "before_qualifying", None]
    assert out["during"] == "before_qualifying"
    assert out["after"][0] == "after_qualifying"
    assert out["history"] == ["before_race", None, 1]
    assert out["racing"] == 0
    assert out["stored"] == out["again"] == 22
    assert out["result"] == ["before_race", "ANT", 1]
    assert out["next"] == 23
    real = [{k: v for k, v in r.items() if k != "id"} for r in run.real if r["round"] == 22]
    assert out["rows"] == real                                     # also: "Red Bull" -> "Red Bull Racing"


def test_bad_or_missing_data_is_not_stored(run):
    out = run("""
before = rows()
u.store_calendar(2026)
good = u.download
def attempt(change):
    def bad(season, rnd, kind):
        d = good(season, rnd, kind).reset_index(drop=True)
        return change(d) if kind == "R" else d
    u.download = bad
    try:
        u.run(T + timedelta(hours=4)); return "waits"
    except u.DataProblem as e:
        return str(e)
out["empty"] = attempt(lambda d: d.iloc[0:0])
out["no_classification"] = attempt(lambda d: d.assign(Position=float("nan")))
out["two_winners"] = attempt(lambda d: d.assign(Position=d["Position"].replace(2, 1)))
out["few_drivers"] = attempt(lambda d: d.head(10))
out["team"] = attempt(lambda d: d.assign(TeamName=d["TeamName"].replace("Ferrari", "Scuderia X")))
out["stored"] = rows() - before
u.download = lambda season, rnd, kind: (lambda d: d if kind == "Q" else d.assign(
    GridPosition=d["GridPosition"].where(d["Abbreviation"] != "ANT", 23)))(good(season, rnd, kind))
u.run(T + timedelta(hours=4))
out["grid"] = [r["grid_position"] for r in api.get("/results/2026/22").json()["results"] if r["driver"] == "ANT"]
""")
    assert out["grid"] == [22]                                     # place 23 of 22 cars = back of the grid
    assert out["empty"] == out["no_classification"] == "waits"
    assert "1 winner" in out["two_winners"]
    assert "driver list" in out["few_drivers"]
    assert "Scuderia X" in out["team"]
    assert out["stored"] == 0


def test_official_correction_is_taken_over(run):
    out = run("""
u.store_calendar(2026); u.run(T + timedelta(hours=4)); n = rows()
first = lambda: api.get("/results/2026/22").json()["results"][0]["driver"]
out["same"] = u.correct_race(2026, 22, "Qatar Grand Prix")         # nothing changed
d = REAL["round"] == 22
p1, p2 = d & (REAL["race_position"] == 1), d & (REAL["race_position"] == 2)
out["old"] = first(); second = REAL.loc[p2, "driver"].iloc[0]
REAL.loc[p1, ["race_position", "race_points"]] = [2, 18]; REAL.loc[p2, ["race_position", "race_points"]] = [1, 25]
night = (T + timedelta(days=1)).replace(hour=3)
u.run(night)
out["new_is_second"] = first() == second; out["count"] = rows() - n
CALLS.clear(); u.run(night + timedelta(days=2, hours=2)); out["calls"] = CALLS   # checked once a day only
""")
    assert out["same"] is False and out["old"] == "ANT"
    assert out["new_is_second"] is True and out["count"] == 0
    assert out["calls"] == []


def test_new_season_starts_without_changes(run):
    """2027 round 1: predicted after qualifying with the 2026 models, stored, and shown as the new season."""
    out = run("""
REAL = pd.concat([REAL, REAL[REAL["round"] == 23].assign(round=1)], ignore_index=True)
S27 = datetime(2027, 3, 14, 15, tzinfo=timezone.utc)
CALENDAR[2027] = [(1, "Australian Grand Prix", S27, S27 - timedelta(hours=23))]
u.run(T + timedelta(days=8), load_calendar=True)
out["gap"] = api.get("/upcoming").json()["race"]
u.run(S27 - timedelta(days=30), load_calendar=True)
d = api.get("/upcoming").json(); out["upcoming"] = [d["race"]["season"], d["race"]["round"], len(d["qualifying_prediction"])]
u.run(S27 - timedelta(hours=8)); out["stage"] = api.get("/upcoming").json()["stage"]
u.run(S27 + timedelta(hours=4))
out["seasons"] = api.get("/seasons").json()["seasons"]
out["leader"] = api.get("/standings/drivers/2027").json()["standings"][0]["points"]
out["unseen"] = api.get("/predict/2027/1").json()["unseen_season"]
out["fantasy"] = api.get("/fantasy/rules").json()["seasons"]
""")
    assert out["gap"] is None
    assert out["upcoming"] == [2027, 1, 22]
    assert out["stage"] == "after_qualifying"
    assert out["seasons"][-1] == 2027 and out["leader"] == 25
    assert out["unseen"] is True and out["fantasy"] == [2026, 2027]


def test_circuit_names_from_2026_on():
    from features import circuit_of
    assert circuit_of(2025, "Spanish Grand Prix") == "Spanish Grand Prix"
    for season in (2026, 2027):
        assert circuit_of(season, "Barcelona Grand Prix") == "Spanish Grand Prix"
        assert circuit_of(season, "Spanish Grand Prix") == "Spanish Grand Prix (Madrid)"
