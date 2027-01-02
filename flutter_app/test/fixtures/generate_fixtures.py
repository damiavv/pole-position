# Saves real backend responses as JSON files for the Flutter widget tests.
# Uses a temporary copy of the database (the real one is not changed).
# Run from the project root:  .venv/Scripts/python.exe flutter_app/test/fixtures/generate_fixtures.py
import json
import os
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(__file__).resolve().parent
tmp = Path(tempfile.mkdtemp()) / "fixtures.db"
shutil.copy(ROOT / "data" / "pole_position.db", tmp)
os.environ["DATABASE_URL"] = f"sqlite:///{tmp.as_posix()}"
os.environ["FANTASY_DEV_AUTH"] = "1"  # Fantasy Mode test login ("dev:<name>"), temporary database only
sys.path.insert(0, str(ROOT / "backend"))
os.chdir(ROOT / "backend")

from fastapi.testclient import TestClient  # noqa: E402
import main  # noqa: E402

PATHS = [
    "/seasons",
    "/seasons/2025/races",
    "/seasons/2026/races",
    "/predict/2026/23",
    "/results/2026/23",
    "/predict/2025/24",
    "/results/2025/24",
    "/predictions/history/2026",
    "/predictions/history/2025",
    "/model/info",
    "/predict/qualifying/2026/23",
    "/predict/qualifying/2025/24",
    "/standings/drivers/2026",
    "/standings/teams/2026",
    "/upcoming",  # {"race": null}: no next race in the calendar
]


def file_name(path):
    return path.strip("/").replace("/", "_").replace("?", "_").replace("=", "_") + ".json"


with TestClient(main.app) as client:
    for p in PATHS:
        r = client.get(p)
        assert r.status_code == 200, (p, r.status_code)
        (OUT / file_name(p)).write_text(json.dumps(r.json(), ensure_ascii=False, indent=1), encoding="utf-8")
        print("saved", file_name(p))

    # Paths with a query: the fake backend matches the path only (drivers_VER.json).
    for p, name in [("/drivers/VER?season=2026", "drivers_VER.json"),
                    ("/compare/drivers/2026?drivers=ANT,VER", "compare_drivers_2026.json")]:
        r = client.get(p)
        assert r.status_code == 200, (p, r.status_code)
        (OUT / name).write_text(json.dumps(r.json(), ensure_ascii=False, indent=1), encoding="utf-8")
        print("saved", name)

    # Fantasy Mode (test user): open race market, save the suggested team (replay: locks and
    # scores it), then the season summary with one scored race.
    auth = {"Authorization": "Bearer dev:fixture"}
    fan = [("/fantasy/rules", None)]
    market = client.get("/fantasy/2026/23", headers=auth)
    assert market.status_code == 200
    (OUT / "fantasy_2026_23.json").write_text(json.dumps(market.json(), ensure_ascii=False, indent=1), encoding="utf-8")
    sugg = market.json()["suggested_team"]
    saved = client.put("/fantasy/2026/23/team", headers=auth,
                       json={"drivers": sugg["drivers"], "constructor": sugg["constructor"]})
    assert saved.status_code == 200
    (OUT / "fantasy_2026_23_team.json").write_text(json.dumps(saved.json(), ensure_ascii=False, indent=1), encoding="utf-8")
    for path in ["/fantasy/rules", "/fantasy/2026"]:
        r = client.get(path, headers=auth)
        assert r.status_code == 200, (path, r.status_code)
        (OUT / file_name(path)).write_text(json.dumps(r.json(), ensure_ascii=False, indent=1), encoding="utf-8")
    # Another user with a saved round 22 team: round 23 starts with that team (carried over)
    auth = {"Authorization": "Bearer dev:fixture_carry"}
    sugg = client.get("/fantasy/2026/22", headers=auth).json()["suggested_team"]
    saved = client.put("/fantasy/2026/22/team", headers=auth,
                       json={"drivers": sugg["drivers"], "constructor": sugg["constructor"]})
    assert saved.status_code == 200
    for path, name in [("/fantasy/2026/23", "fantasy_2026_23_carried.json"), ("/fantasy/2026", "fantasy_2026_carried.json")]:
        r = client.get(path, headers=auth)
        assert r.status_code == 200, (path, r.status_code)
        (OUT / name).write_text(json.dumps(r.json(), ensure_ascii=False, indent=1), encoding="utf-8")
    print("saved fantasy fixtures")

    # The next race (GET /upcoming): round 23 without its result, before and after qualifying.
    # Last step, because it changes the (temporary) database.
    from datetime import datetime, timezone
    event = "Abu Dhabi Grand Prix"
    with main.SessionLocal() as s:
        s.execute(main.RaceSchedule.__table__.delete())
        s.add(main.RaceSchedule(season=2026, round=23, event=event, start_time=datetime(2026, 12, 6, 13, tzinfo=timezone.utc)))
        s.execute(main.RaceResult.__table__.delete().where(main.RaceResult.season == 2026, main.RaceResult.round == 23))
        s.commit()
    main.refresh_data(force=True)
    entries = [{k: d[k] for k in ("driver", "driver_name", "team", "qualifying_position")}
               for d in json.loads((OUT / "predict_2026_23.json").read_text(encoding="utf-8"))["drivers"]]
    for name in ("upcoming_before.json", "upcoming_after.json"):
        if name == "upcoming_after.json":
            assert client.post("/predict/upcoming", json={"season": 2026, "round": 23, "event": event, "entries": entries}).status_code == 200
        else:
            with main.SessionLocal() as s:
                old = s.scalars(main.select(main.Prediction).where(main.Prediction.season == 2026, main.Prediction.round == 23)).all()
                for p in old:
                    s.delete(p)
                s.commit()
        (OUT / name).write_text(json.dumps(client.get("/upcoming").json(), ensure_ascii=False, indent=1), encoding="utf-8")
        print("saved", name)

