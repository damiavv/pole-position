# Loads race start times from FastF1's event schedule into the race_schedule table
# (Feature 2: live Fantasy Mode picks lock when the race starts).
# Run from backend/:  python load_schedule.py 2027      (one or more seasons)
# Existing rows of those seasons are replaced; other tables are not changed.
import sys
import tempfile
from pathlib import Path

import fastf1
import pandas as pd
from sqlalchemy import delete

from database import Base, SessionLocal, engine
from models import RaceSchedule

# FastF1 cache outside the project folder (it is only needed while loading)
CACHE = Path(tempfile.gettempdir()) / "pole_position_fastf1"


def race_starts(season):
    """[(round, event, start time in UTC)] for the Grands Prix of a season."""
    schedule = fastf1.get_event_schedule(season, include_testing=False)
    rows = []
    for _, ev in schedule.iterrows():
        for n in range(1, 6):
            if ev.get(f"Session{n}") == "Race" and pd.notna(ev.get(f"Session{n}DateUtc")):
                start = pd.Timestamp(ev[f"Session{n}DateUtc"]).tz_localize("UTC").to_pydatetime()
                rows.append((int(ev["RoundNumber"]), ev["EventName"], start))
    return rows


def main(seasons):
    CACHE.mkdir(parents=True, exist_ok=True)
    fastf1.Cache.enable_cache(str(CACHE))
    Base.metadata.create_all(engine)
    for season in seasons:
        rows = race_starts(season)
        if not rows:
            print(f"{season}: no schedule available in FastF1 yet")
            continue
        with SessionLocal() as session:
            session.execute(delete(RaceSchedule).where(RaceSchedule.season == season))
            session.add_all(RaceSchedule(season=season, round=r, event=e, start_time=t) for r, e, t in rows)
            session.commit()
        print(f"{season}: {len(rows)} races saved (round 1 starts {rows[0][2]:%Y-%m-%d %H:%M} UTC)")


if __name__ == "__main__":
    main([int(s) for s in sys.argv[1:]] or [2026])
