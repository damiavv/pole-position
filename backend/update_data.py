# Automatic data updates (2027-01). Runs every hour as a Cloud Run job (Cloud Scheduler):
#   1. race calendar  -> race_schedule (once a day)
#   2. after a race   -> race_results, then the prediction history is completed
#   3. after qualifying, before the race -> winner/podium prediction saved as "before_race"
# The API notices new data by itself (main.refresh_data), so no restart is needed.
# Same source and columns as ml/data_collection_2026.ipynb (FastF1). Data that looks wrong is
# never stored: the job stops with an error and tries again the next hour.
# Run by hand from backend/:  python update_data.py            (--calendar also reloads the calendar)
import argparse
import sys
import tempfile
from datetime import datetime, timedelta, timezone
from pathlib import Path

import pandas as pd
from sqlalchemy import delete, func, insert, select

from database import Base, SessionLocal, engine
from models import DataUpdate, FantasyTeam, RaceResult, RaceSchedule, RaceScore

CACHE = Path(tempfile.gettempdir()) / "pole_position_fastf1"
RACE_LENGTH = timedelta(hours=3)          # results are not looked up earlier than this after the start
QUALI_LENGTH = timedelta(hours=1, minutes=15)
CORRECTION_DAYS = 7                       # a race can still change after it (penalties, disqualifications)

# FastF1's two sources name some teams differently; one name per team is used in the dataset
TEAM_RENAMES = {
    "Red Bull": "Red Bull Racing",
    "Alpine F1 Team": "Alpine",
    "RB F1 Team": "Racing Bulls",
    "RB": "Racing Bulls",
    "Haas": "Haas F1 Team",
    "Cadillac": "Cadillac F1 Team",
}
COLUMNS = ["season", "round", "event", "driver", "driver_name", "team", "grid_position", "race_position",
           "race_points", "winner", "podium", "qualifying_position"]


class DataProblem(Exception):
    """The downloaded data looks wrong, so it is not stored."""


def as_utc(dt):
    return dt.replace(tzinfo=timezone.utc) if dt.tzinfo is None else dt


# ---------- Download (FastF1) ----------

def setup_fastf1():
    import fastf1
    CACHE.mkdir(parents=True, exist_ok=True)
    fastf1.Cache.enable_cache(str(CACHE))
    return fastf1


def download(season, round_number, kind):
    """Results table of a session ("R" or "Q"); empty if it is not published yet."""
    fastf1 = setup_fastf1()
    with fastf1.Cache.disabled():         # an early, incomplete answer must not be reused
        session = fastf1.get_session(season, round_number, kind)
        session.load(laps=False, telemetry=False, weather=False, messages=False)
        return session.results.copy()


def calendar(season):
    """[(round, event, race start, qualifying start)] in UTC; empty if FastF1 has no calendar yet."""
    schedule = setup_fastf1().get_event_schedule(season, include_testing=False)
    rows = []
    for _, ev in schedule.iterrows():
        times = {ev.get(f"Session{n}"): ev.get(f"Session{n}DateUtc") for n in range(1, 6)}
        if pd.notna(times.get("Race")):
            start, quali = (None if pd.isna(t) else pd.Timestamp(t).tz_localize("UTC").to_pydatetime()
                            for t in (times["Race"], times.get("Qualifying")))
            rows.append((int(ev["RoundNumber"]), ev["EventName"], start, quali))
    return rows


# ---------- Checks ----------

def clean_teams(names, known, first_round):
    """One name per team. A new team name is only accepted in round 1 (teams do not change name
    during a season), otherwise a different spelling would split a team's points."""
    names = names.replace(TEAM_RENAMES)
    new = set(names) - known
    if new and not first_round:
        raise DataProblem(f"unknown team name(s) {sorted(new)}; add them to TEAM_RENAMES")
    if new:
        print(f"  New team name(s) this season: {sorted(new)}")
    return names


def race_rows(race, quali, season, round_number, event, known_teams):
    """The 12 dataset columns for one race, checked. None if it is not completely published yet."""
    if race.empty or quali.empty:
        return None
    if race["Position"].isna().all() or race["GridPosition"].isna().all() or race["Points"].isna().all():
        return None                                    # the official classification is not out yet
    df = pd.DataFrame({
        "season": season, "round": round_number, "event": event,
        "driver": race["Abbreviation"], "driver_name": race["FullName"], "team": race["TeamName"],
        # some sources give a place behind the last car (23 of 22) for a start from the back
        "grid_position": race["GridPosition"].clip(upper=len(race)), "race_position": race["Position"], "race_points": race["Points"],
    }).reset_index(drop=True)
    df["winner"] = (df["race_position"] == 1).astype(int)
    df["podium"] = (df["race_position"] <= 3).astype(int)
    df = df.merge(quali[["Abbreviation", "Position"]].rename(
        columns={"Abbreviation": "driver", "Position": "qualifying_position"}), on="driver", how="left")

    if len(df) < 16 or df["driver"].duplicated().any() or df[["driver", "driver_name", "team"]].isna().any().any():
        raise DataProblem(f"incomplete or double driver list ({len(df)} rows)")
    if not df["driver"].str.fullmatch(r"[A-Z]{3}").all():
        raise DataProblem("a driver has no 3-letter code")
    if df["winner"].sum() != 1 or df["podium"].sum() != 3:
        raise DataProblem("not exactly 1 winner and 3 podium places")
    if df.loc[df["race_position"].notna(), "race_points"].isna().any() or df["grid_position"].isna().sum() > 4:
        raise DataProblem("points or grid positions are missing")
    if df["qualifying_position"].isna().sum() > 6:
        raise DataProblem("most of the qualifying result is missing")
    df["race_points"] = df["race_points"].fillna(0.0)
    df["team"] = clean_teams(df["team"], known_teams, round_number == 1)
    return df[COLUMNS]


def records(df):
    rows = df.astype(object).where(df.notna(), None).to_dict(orient="records")
    for row in rows:
        for col in ("grid_position", "race_position", "qualifying_position"):
            row[col] = None if row[col] is None else int(row[col])
    return rows


# ---------- Database ----------

def log_update(session, what, season, round_number=None):
    """One line per change. The API reloads its data when this table changes."""
    session.add(DataUpdate(created_at=datetime.now(timezone.utc), what=what, season=season, round=round_number))


def store_calendar(season):
    rows = [r[:3] for r in calendar(season)]
    if not rows:
        print(f"Calendar {season}: not available yet")
        return
    with SessionLocal() as session:
        old = {(r.round, r.event, as_utc(r.start_time))
               for r in session.scalars(select(RaceSchedule).where(RaceSchedule.season == season))}
        if old == set(rows):
            return
        session.execute(delete(RaceSchedule).where(RaceSchedule.season == season))
        session.add_all(RaceSchedule(season=season, round=r, event=e, start_time=t) for r, e, t in rows)
        log_update(session, "calendar", season)
        session.commit()
    print(f"Calendar {season}: {len(rows)} races stored")


def known_teams(session, season):
    """Team names of the latest two seasons in the database."""
    return set(session.scalars(select(RaceResult.team).where(RaceResult.season >= season - 1).distinct()))


def store_race(season, round_number, event):
    """Store one finished race. False if the results are not published yet."""
    with SessionLocal() as session:
        teams = known_teams(session, season)
    df = race_rows(download(season, round_number, "R"), download(season, round_number, "Q"),
                   season, round_number, event, teams)
    if df is None:
        print(f"{season} round {round_number} {event}: results not published yet")
        return False
    with SessionLocal() as session:
        session.execute(insert(RaceResult), records(df))
        log_update(session, "race", season, round_number)
        session.commit()
    print(f"{season} round {round_number} {event}: stored, winner {df.loc[df['winner'] == 1, 'driver'].iloc[0]}")
    return True


def correct_race(season, round_number, event):
    """Look at a recent race again and take over an official correction."""
    with SessionLocal() as session:
        teams = known_teams(session, season)
        old = session.scalars(select(RaceResult).where(
            RaceResult.season == season, RaceResult.round == round_number)).all()
        old = {r.driver: (r.grid_position, r.race_position, r.race_points, r.qualifying_position) for r in old}
    df = race_rows(download(season, round_number, "R"), download(season, round_number, "Q"),
                   season, round_number, event, teams)
    if df is None:
        return False
    rows = records(df)
    new = {r["driver"]: (r["grid_position"], r["race_position"], r["race_points"], r["qualifying_position"]) for r in rows}
    if new == old:
        return False
    with SessionLocal() as session:
        session.execute(delete(RaceResult).where(RaceResult.season == season, RaceResult.round == round_number))
        session.execute(insert(RaceResult), rows)
        # Fantasy scores of this race are calculated again from the corrected result
        team_ids = select(FantasyTeam.id).where(FantasyTeam.season == season, FantasyTeam.round == round_number)
        session.execute(delete(RaceScore).where(RaceScore.team_id.in_(team_ids)))
        log_update(session, "correction", season, round_number)
        session.commit()
    print(f"{season} round {round_number} {event}: corrected")
    return True


def predict_next(season, round_number, event):
    """Save the prediction for a race from its qualifying result. The real grid (penalties) is not
    published before the race, so the qualifying order is used as the grid."""
    quali = download(season, round_number, "Q")
    if quali.empty or quali["Position"].notna().sum() < 10:
        print(f"{season} round {round_number} {event}: qualifying not published yet")
        return False
    with SessionLocal() as session:
        quali["TeamName"] = clean_teams(quali["TeamName"], known_teams(session, season), round_number == 1)
    quali = quali.sort_values("Position", na_position="last", kind="stable")
    if len(quali) < 16 or quali["Abbreviation"].duplicated().any() or quali["Position"].min() != 1:
        raise DataProblem("qualifying result is incomplete")
    import main
    main.refresh_data(force=True)
    saved = main.predict_upcoming(main.UpcomingRace(season=season, round=round_number, event=event, entries=[
        main.QualifyingEntry(driver=r.Abbreviation, driver_name=r.FullName, team=r.TeamName,
                             qualifying_position=int(r.Position) if pd.notna(r.Position) else place)
        for place, r in enumerate(quali.itertuples(), start=1)
    ]))
    print(f"{season} round {round_number} {event}: prediction saved, favourite {saved['drivers'][0]['driver']}")
    return True


# ---------- One run ----------

def run(now=None, load_calendar=False):
    now = now or datetime.now(timezone.utc)
    Base.metadata.create_all(engine)
    with SessionLocal() as session:
        latest = session.scalar(select(func.max(RaceResult.season)))
    seasons = range(latest, max(now.year, latest) + 1)
    if load_calendar or now.hour == 3:
        for season in seasons:
            store_calendar(season)

    changed = False
    for season in seasons:
        with SessionLocal() as session:
            plan = session.scalars(select(RaceSchedule).where(RaceSchedule.season == season)
                                   .order_by(RaceSchedule.round)).all()
            done = set(session.scalars(select(RaceResult.round).where(RaceResult.season == season).distinct()))
        for race in plan:
            start = as_utc(race.start_time)
            if race.round in done:
                # Once a day, only for the latest race: later races already built on the older ones
                if race.round == max(done) and now.hour == 3 and now - start < timedelta(days=CORRECTION_DAYS):
                    changed |= correct_race(season, race.round, race.event)
                continue
            if now >= start + RACE_LENGTH:
                if not store_race(season, race.round, race.event):
                    break                                  # races are stored in order, without gaps
                changed = True
                continue
            # The next race: predict it once qualifying is over
            if start - timedelta(hours=30) <= now < start and not predicted(season, race.round):
                quali_start = next((q for r, _, _, q in calendar(season) if r == race.round), None)
                if quali_start and now >= quali_start + QUALI_LENGTH:
                    predict_next(season, race.round, race.event)
            break
    if changed:
        import main                                        # fills in the prediction history if needed
        main.refresh_data(force=True)
        main.save_missing_predictions()
    print(f"Done ({now:%Y-%m-%d %H:%M} UTC){'' if changed else ': no new race results'}")


def predicted(season, round_number):
    from models import Prediction
    with SessionLocal() as session:
        return session.scalar(select(func.count()).select_from(Prediction).where(
            Prediction.season == season, Prediction.round == round_number)) > 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--calendar", action="store_true", help="also reload the race calendar")
    parser.add_argument("--now", help="pretend it is this UTC time (tests only), e.g. 2026-11-22T12:00")
    args = parser.parse_args()
    at = datetime.fromisoformat(args.now).replace(tzinfo=timezone.utc) if args.now else None
    try:
        run(at, args.calendar)
    except DataProblem as problem:
        sys.exit(f"DATA PROBLEM, nothing stored: {problem}")
