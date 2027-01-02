# Pole Position backend (FastAPI)
# Step 1: load the saved models and expose a health check.
# Step 2: prediction endpoint for a race in the historical CSV.
# Step 3: statistics endpoints - list of seasons and races in a season.
# Step 4: race results endpoint.
# Step 5: driver and team standings (Grand Prix points only; sprints are not in the dataset).
# Step 6: driver comparison (season summary, round-by-round points, head-to-head).
# Step 7: CORS so the Flutter app can call the API.
# Step 9: read the results from the database (SQLAlchemy) instead of the CSV.
# Step 10: predict an upcoming race from its qualifying results (POST /predict/upcoming).
# Step 11: driver details across seasons (GET /drivers/{code}).
# Step 12: team details across seasons (GET /teams/{team}).
# Step 13: prediction insights (inputs per driver in predictions + GET /model/info).
# Step 14: prediction history (predictions saved before the race, compared with the actual result).
# Step 0.3 (2026): pre-race predictions for every race of an unseen season are saved automatically
#   at startup (source "backfilled", using only pre-race information); predictions sent through
#   POST /predict/upcoming are saved with source "before_race".
# Feature 1 (qualifying): pole and top-10 predictions made BEFORE qualifying
#   (GET /predict/qualifying/{season}/{round}, POST /predict/qualifying/upcoming).
# Feature 2 (Fantasy Mode): single-player fantasy game with Firebase login (/fantasy/...).
# Automatic updates (2027-01): update_data.py adds new races every hour; refresh_data() reloads the data
#   without a restart, and GET /upcoming shows the next race with its prediction.

import os
import threading
import time
from datetime import datetime, timezone
from functools import lru_cache
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import selectinload

import fantasy
from auth import current_user
from database import Base, SessionLocal, engine
from features import build_features, build_quali_features
from models import DataUpdate, FantasyTeam, Prediction, PredictionEntry, RaceResult, RaceSchedule, RaceScore, TeamPick

# Create any missing tables (e.g. predictions); existing tables and data are not changed
Base.metadata.create_all(engine)

# Project root is one level above backend/
BASE_DIR = Path(__file__).resolve().parent.parent
MODELS_DIR = BASE_DIR / "models"

# Load both model bundles once, when the server starts
winner_bundle = joblib.load(MODELS_DIR / "winner_model.joblib")
podium_bundle = joblib.load(MODELS_DIR / "podium_model.joblib")
# Qualifying models (ml/qualifying_models.ipynb): pole position and top 10, before qualifying
pole_bundle = joblib.load(MODELS_DIR / "pole_model.joblib")
top10_bundle = joblib.load(MODELS_DIR / "top10_model.joblib")


def load_results() -> pd.DataFrame:
    """Read all race results from the database, in the same row order as the CSV."""
    query = select(RaceResult).order_by(RaceResult.id)  # id = CSV row order (needed for the stable sort)
    df = pd.read_sql(query, engine)
    return df.drop(columns=["id"])


# Load the dataset once
# raw_df: original results, used for statistics (grid 0 = pit-lane start is kept)
raw_df = load_results()
# features_df: model features, built with the same logic as the notebook
features_df = build_features(raw_df)
# quali_features_df: race features + pre-qualifying features (qualifying models)
quali_features_df = build_quali_features(raw_df)


def data_version():
    """Changes whenever races are added or corrected (update_data.py writes data_updates)."""
    with SessionLocal() as session:
        return (session.scalar(select(func.count()).select_from(RaceResult)),
                session.scalar(select(func.max(DataUpdate.id))))


REFRESH_SECONDS = 60          # the database is asked for changes at most once a minute
_refresh_lock = threading.Lock()
_last_check = time.monotonic()
_version = data_version()


def refresh_data(force: bool = False):
    """Reload the data if it changed in the database. Runs before every request, so new races appear
    without a restart. If the check fails, the API keeps answering with the data it has."""
    global raw_df, features_df, quali_features_df, _last_check, _version
    if not force and time.monotonic() - _last_check < REFRESH_SECONDS:
        return
    with _refresh_lock:
        if not force and time.monotonic() - _last_check < REFRESH_SECONDS:
            return                                     # another request has just checked
        _last_check = time.monotonic()
        try:
            version = data_version()
            if version == _version:
                return
            raw = load_results()
            features, quali_features = build_features(raw), build_quali_features(raw)
        except Exception as e:
            if force:
                raise
            print(f"Data refresh failed, keeping the current data: {e!r}")
            return
        raw_df, features_df, quali_features_df, _version = raw, features, quali_features, version
        fantasy_market.cache_clear()
        print(f"Data reloaded: {len(raw_df)} rows")


def refresh_before_request():
    refresh_data()


def to_int(value):
    """Convert a number to int, or None if it is missing (NaN)."""
    return None if pd.isna(value) else int(value)


def avg_grid(d):
    """Average grid position of the rows in d. A pit-lane start (grid 0) counts as the
    back of the grid (number of drivers in that race), the same rule as the ML features."""
    field_size = raw_df.groupby(["season", "round"])["driver"].transform("count").loc[d.index]
    grid = d["grid_position"].where(d["grid_position"] != 0, field_size)
    return None if grid.isna().all() else round(float(grid.mean()), 2)

app = FastAPI(title="Pole Position API", dependencies=[Depends(refresh_before_request)])

# CORS: allow the Flutter app to call this API from a browser (the Android app does not need CORS).
# CORS_ORIGINS = comma-separated list of allowed web origins; "*" (any origin, the default)
# is for local development. On Cloud Run it is set to the web origins actually used.
CORS_ORIGINS = [o.strip() for o in os.getenv("CORS_ORIGINS", "*").split(",") if o.strip()]
# GET for reading; POST for sending qualifying results to /predict/upcoming;
# PUT for saving a Fantasy Mode team (with the login token in the Authorization header).
app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_methods=["GET", "POST", "PUT"],
    allow_headers=["*"],
)


@app.get("/")
def health_check():
    return {
        "status": "ok",
        "winner_model": winner_bundle["model_name"],
        "podium_model": podium_bundle["model_name"],
        "pole_model": pole_bundle["model_name"],
        "top10_model": top10_bundle["model_name"],
        "features": winner_bundle["features"],
        "database": engine.url.get_backend_name(),
        "rows": len(raw_df),
    }


def predict_proba(bundle, rows):
    """Raw model probability for each driver row."""
    X = rows[bundle["features"]].fillna(bundle["impute_medians"])
    return bundle["model"].predict_proba(X)[:, 1]


# Seasons the saved models were trained on (2021-2025); later seasons are unseen
TRAINED_SEASONS = {int(s) for s in winner_bundle["trained_seasons"]}


def rank_drivers(race):
    """Predict, normalise and rank the drivers of one race (used by both prediction endpoints)."""
    race = race.copy()
    p_win = predict_proba(winner_bundle, race)
    p_pod = predict_proba(podium_bundle, race)

    # Normalise within the race for display
    # winner chance sums to 100%; podium chance = min(3p / sum(p), 1)
    race["winner_chance"] = p_win / p_win.sum()
    race["podium_chance"] = np.minimum(3 * p_pod / p_pod.sum(), 1)

    race = race.sort_values("winner_chance", ascending=False)

    drivers = [
        {
            "rank": i + 1,
            "driver": r.driver,
            "driver_name": r.driver_name,
            "team": r.team,
            "grid_position": None if pd.isna(r.grid_position) else int(r.grid_position),
            "qualifying_position": None if pd.isna(r.qualifying_position) else int(r.qualifying_position),
            "winner_chance": round(float(r.winner_chance), 4),
            "podium_chance": round(float(r.podium_chance), 4),
            # Step 13: the pre-race values the models used (before missing values are filled)
            "inputs": prediction_inputs(r),
        }
        for i, r in enumerate(race.itertuples())
    ]
    return drivers


def prediction_inputs(r):
    """Pre-race feature values for one driver row, for the Prediction insights screen.
    None = no history yet this season (the model then uses the training median)."""
    def num(value, digits=2):
        return None if pd.isna(value) else round(float(value), digits)
    return {
        "grid_position": to_int(r.grid_position),               # pit-lane start already moved to the back
        "qualifying_position": to_int(r.qualifying_position),
        "driver_points_before": num(r.driver_points_before, 1),
        "constructor_points_before": num(r.constructor_points_before, 1),
        "previous_finish": to_int(r.previous_finish),
        "recent_avg_finish": num(r.recent_avg_finish),           # average of the previous 3 races
    }


@app.get("/predict/{season}/{round_number}")
def predict_race(season: int, round_number: int):
    race = features_df[(features_df["season"] == season) & (features_df["round"] == round_number)]
    if race.empty:
        raise HTTPException(status_code=404, detail=f"No race found for season {season}, round {round_number}")

    return {
        "season": season,
        "round": round_number,
        "event": race["event"].iloc[0],
        # Step 0.2 (2026): True when the models never saw this season in training
        "unseen_season": season not in TRAINED_SEASONS,
        "drivers": rank_drivers(race),
    }


# ---------- Step 10: predict an upcoming race from its qualifying results ----------

class QualifyingEntry(BaseModel):
    driver: str = Field(min_length=3, max_length=3)            # driver code, e.g. NOR
    driver_name: str
    team: str                                                  # use the same team names as the dataset
    qualifying_position: int = Field(ge=1)
    grid_position: int | None = Field(default=None, ge=0)      # None = same as qualifying; 0 = pit-lane start


class UpcomingRace(BaseModel):
    season: int
    round: int = Field(ge=1)
    event: str
    entries: list[QualifyingEntry] = Field(min_length=2)


@app.post("/predict/upcoming")
def predict_upcoming(race_in: UpcomingRace, save: bool = True):
    """save=True (default) stores the prediction for Prediction history (Step 14).
    Use save=false for "what-if" grids that should not appear in the history."""
    season, round_number = race_in.season, race_in.round

    # The race must not already be in the database (use GET /predict/... for past races)
    if ((raw_df["season"] == season) & (raw_df["round"] == round_number)).any():
        raise HTTPException(status_code=409, detail=f"Season {season}, round {round_number} is already in the database")

    # History features need every earlier round of the same season
    done = set(raw_df.loc[raw_df["season"] == season, "round"])
    missing = [r for r in range(1, round_number) if r not in done]
    if missing:
        raise HTTPException(status_code=400, detail=f"Results missing for earlier rounds of {season}: {missing}")

    codes = [e.driver.upper() for e in race_in.entries]
    if len(set(codes)) != len(codes):
        raise HTTPException(status_code=400, detail="Each driver can appear only once")

    # New rows: pre-race information only; race results are unknown (NaN)
    new_rows = pd.DataFrame([
        {
            "season": season, "round": round_number, "event": race_in.event,
            "driver": e.driver.upper(), "driver_name": e.driver_name, "team": e.team,
            "grid_position": float(e.qualifying_position if e.grid_position is None else e.grid_position),
            "race_position": np.nan, "race_points": np.nan, "winner": np.nan, "podium": np.nan,
            "qualifying_position": float(e.qualifying_position),
        }
        for e in race_in.entries
    ])

    # Same feature code as the notebook, on history + the new race
    combined = build_features(pd.concat([raw_df, new_rows], ignore_index=True))
    race = combined[(combined["season"] == season) & (combined["round"] == round_number)]
    drivers = rank_drivers(race)

    # Step 14: store the prediction as it is now (before the race)
    saved = save_prediction(season, round_number, race_in.event, drivers, source="before_race") if save else None

    return {
        "season": season,
        "round": round_number,
        "event": race_in.event,
        "saved_prediction": saved,
        "drivers": drivers,
    }


# ---------- Feature 1: qualifying prediction (before qualifying) ----------

def rank_qualifying(race):
    """Pole and top-10 chances for one race, from pre-qualifying information only."""
    race = race.copy()
    p_pole = predict_proba(pole_bundle, race)
    p_top10 = predict_proba(top10_bundle, race)

    # Normalise within the race for display (same idea as winner/podium):
    # pole chance sums to 100%; top-10 chance = min(10p / sum(p), 1)
    race["pole_chance"] = p_pole / p_pole.sum()
    race["top10_chance"] = np.minimum(10 * p_top10 / p_top10.sum(), 1)
    race = race.sort_values("pole_chance", ascending=False, kind="stable")

    def num(value, digits=2):
        return None if pd.isna(value) else round(float(value), digits)

    return [
        {
            "rank": i + 1,
            "driver": r.driver,
            "driver_name": r.driver_name,
            "team": r.team,
            "pole_chance": round(float(r.pole_chance), 4),
            "top10_chance": round(float(r.top10_chance), 4),
            # Actual result, only for races that already happened (None before qualifying)
            "actual_qualifying_position": to_int(r.qualifying_position),
            # Pre-qualifying values the models used (None = no history; the training median is used)
            "inputs": {
                "previous_quali": to_int(r.previous_quali),
                "recent_avg_quali": num(r.recent_avg_quali),          # average of the previous 3 races
                "circuit_avg_quali": num(r.circuit_avg_quali),        # same circuit, earlier seasons
                "driver_points_before": num(r.driver_points_before, 1),
                "constructor_points_before": num(r.constructor_points_before, 1),
                "previous_finish": to_int(r.previous_finish),
                "recent_avg_finish": num(r.recent_avg_finish),
            },
        }
        for i, r in enumerate(race.itertuples())
    ]


@app.get("/predict/qualifying/{season}/{round_number}")
def predict_qualifying(season: int, round_number: int):
    """Qualifying prediction for a race in the database, using only information from
    before that qualifying session (its own qualifying and race results are not used)."""
    race = quali_features_df[(quali_features_df["season"] == season) & (quali_features_df["round"] == round_number)]
    if race.empty:
        raise HTTPException(status_code=404, detail=f"No race found for season {season}, round {round_number}")
    return {
        "season": season,
        "round": round_number,
        "event": race["event"].iloc[0],
        "unseen_season": season not in TRAINED_SEASONS,
        "drivers": rank_qualifying(race),
    }


class LineupEntry(BaseModel):
    driver: str = Field(min_length=3, max_length=3)            # driver code, e.g. NOR
    driver_name: str
    team: str                                                  # use the same team names as the dataset


class UpcomingQualifying(BaseModel):
    season: int
    round: int = Field(ge=1)
    event: str                                                 # used for the circuit history
    entries: list[LineupEntry] = Field(min_length=2)


@app.post("/predict/qualifying/upcoming")
def predict_qualifying_upcoming(race_in: UpcomingQualifying):
    """Qualifying prediction for a race that is not in the database yet, from the line-up only.
    Not saved (qualifying predictions have no history yet)."""
    season, round_number = race_in.season, race_in.round
    if ((raw_df["season"] == season) & (raw_df["round"] == round_number)).any():
        raise HTTPException(status_code=409, detail=f"Season {season}, round {round_number} is already in the database")
    done = set(raw_df.loc[raw_df["season"] == season, "round"])
    missing = [r for r in range(1, round_number) if r not in done]
    if missing:
        raise HTTPException(status_code=400, detail=f"Results missing for earlier rounds of {season}: {missing}")
    codes = [e.driver.upper() for e in race_in.entries]
    if len(set(codes)) != len(codes):
        raise HTTPException(status_code=400, detail="Each driver can appear only once")

    # New rows: line-up only; qualifying and race results are unknown (NaN)
    new_rows = pd.DataFrame([
        {
            "season": season, "round": round_number, "event": race_in.event,
            "driver": e.driver.upper(), "driver_name": e.driver_name, "team": e.team,
            "grid_position": np.nan, "race_position": np.nan, "race_points": np.nan,
            "winner": np.nan, "podium": np.nan, "qualifying_position": np.nan,
        }
        for e in race_in.entries
    ])
    combined = build_quali_features(pd.concat([raw_df, new_rows], ignore_index=True))
    race = combined[(combined["season"] == season) & (combined["round"] == round_number)]
    return {
        "season": season,
        "round": round_number,
        "event": race_in.event,
        "unseen_season": season not in TRAINED_SEASONS,
        "drivers": rank_qualifying(race),
    }


@app.get("/seasons")
def list_seasons():
    seasons = sorted(int(s) for s in features_df["season"].unique())
    return {"seasons": seasons}


@app.get("/seasons/{season}/races")
def list_races(season: int):
    season_df = features_df[features_df["season"] == season]
    if season_df.empty:
        raise HTTPException(status_code=404, detail=f"No data for season {season}")

    races = (
        season_df[["round", "event"]]
        .drop_duplicates()
        .sort_values("round")
    )
    return {
        "season": season,
        "races": [{"round": int(r.round), "event": r.event} for r in races.itertuples()],
    }


@app.get("/results/{season}/{round_number}")
def race_results(season: int, round_number: int):
    race = raw_df[(raw_df["season"] == season) & (raw_df["round"] == round_number)]
    if race.empty:
        raise HTTPException(status_code=404, detail=f"No race found for season {season}, round {round_number}")

    # Finishing order; drivers with no finishing position (did not start) go last
    race = race.sort_values("race_position", na_position="last")

    results = [
        {
            "position": to_int(r.race_position),
            "driver": r.driver,
            "driver_name": r.driver_name,
            "team": r.team,
            "grid_position": to_int(r.grid_position),
            "qualifying_position": to_int(r.qualifying_position),
            "points": float(r.race_points),
        }
        for r in race.itertuples()
    ]

    return {
        "season": season,
        "round": round_number,
        "event": race["event"].iloc[0],
        "results": results,
    }


STANDINGS_NOTE = "Grand Prix points only. Sprint race points are not included in the dataset."


def season_up_to(season: int, after_round: int | None):
    """Rows for a season, up to and including after_round (all rounds if None)."""
    season_df = raw_df[raw_df["season"] == season]
    if season_df.empty:
        raise HTTPException(status_code=404, detail=f"No data for season {season}")
    if after_round is not None:
        season_df = season_df[season_df["round"] <= after_round]
        if season_df.empty:
            raise HTTPException(status_code=404, detail=f"No races up to round {after_round} in season {season}")
    return season_df


@app.get("/standings/drivers/{season}")
def driver_standings(season: int, after_round: int | None = None):
    season_df = season_up_to(season, after_round).sort_values("round", kind="stable")

    table = (
        season_df.groupby("driver")  # by code only: one driver can have two name spellings in the CSV
        .agg(driver_name=("driver_name", "last"),
             points=("race_points", "sum"), wins=("winner", "sum"),
             podiums=("podium", "sum"), races=("round", "count"),
             team=("team", "last"))  # latest team (some drivers changed team mid-season)
        .reset_index()
        .sort_values(["points", "wins", "podiums"], ascending=False)  # tie-break: wins, then podiums
    )

    return {
        "season": season,
        "after_round": int(season_df["round"].max()),
        "note": STANDINGS_NOTE,
        "standings": [
            {"position": i + 1, "driver": r.driver, "driver_name": r.driver_name, "team": r.team,
             "points": float(r.points), "wins": int(r.wins), "podiums": int(r.podiums), "races": int(r.races)}
            for i, r in enumerate(table.itertuples())
        ],
    }


@app.get("/standings/teams/{season}")
def team_standings(season: int, after_round: int | None = None):
    season_df = season_up_to(season, after_round)

    table = (
        season_df.groupby("team")
        .agg(points=("race_points", "sum"), wins=("winner", "sum"), podiums=("podium", "sum"))
        .reset_index()
        .sort_values(["points", "wins", "podiums"], ascending=False)  # tie-break: wins, then podiums
    )

    return {
        "season": season,
        "after_round": int(season_df["round"].max()),
        "note": STANDINGS_NOTE,
        "standings": [
            {"position": i + 1, "team": r.team, "points": float(r.points),
             "wins": int(r.wins), "podiums": int(r.podiums)}
            for i, r in enumerate(table.itertuples())
        ],
    }


@app.get("/compare/drivers/{season}")
def compare_drivers(season: int, drivers: str):
    """Compare drivers in one season. drivers = comma-separated codes, e.g. NOR,PIA"""
    codes = [c.strip().upper() for c in drivers.split(",") if c.strip()]
    if len(codes) < 2:
        raise HTTPException(status_code=400, detail="Give at least 2 driver codes, e.g. drivers=NOR,PIA")

    season_df = season_up_to(season, None).sort_values("round", kind="stable")
    missing = [c for c in codes if c not in set(season_df["driver"])]
    if missing:
        raise HTTPException(status_code=404, detail=f"Drivers not found in season {season}: {', '.join(missing)}")

    comparison = []
    for code in codes:
        d = season_df[season_df["driver"] == code]
        comparison.append({
            "driver": code,
            "driver_name": d["driver_name"].iloc[-1],
            "team": d["team"].iloc[-1],
            "summary": {
                "races": int(len(d)),
                "points": float(d["race_points"].sum()),
                "wins": int(d["winner"].sum()),
                "podiums": int(d["podium"].sum()),
                "best_finish": to_int(d["race_position"].min()),
                "avg_finish": None if d["race_position"].isna().all() else round(float(d["race_position"].mean()), 2),
                "avg_grid": avg_grid(d),
            },
            # Round-by-round data for charts
            "rounds": [
                {"round": int(r.round), "event": r.event, "position": to_int(r.race_position),
                 "points": float(r.race_points), "cumulative_points": float(c)}
                for r, c in zip(d.itertuples(), d["race_points"].cumsum())
            ],
        })

    result = {"season": season, "drivers": comparison}

    # Head-to-head: only for exactly 2 drivers, in races where both have a finishing position
    if len(codes) == 2:
        a = season_df[season_df["driver"] == codes[0]][["round", "race_position"]]
        b = season_df[season_df["driver"] == codes[1]][["round", "race_position"]]
        both = a.merge(b, on="round", suffixes=("_a", "_b")).dropna()
        result["head_to_head"] = {
            "races_compared": int(len(both)),
            codes[0]: int((both["race_position_a"] < both["race_position_b"]).sum()),
            codes[1]: int((both["race_position_b"] < both["race_position_a"]).sum()),
        }

    return result


# ---------- Step 11: driver details across seasons ----------

def mean_or_none(series):
    """Average rounded to 2 decimals, or None if every value is missing."""
    return None if series.isna().all() else round(float(series.mean()), 2)


@app.get("/drivers/{code}")
def driver_details(code: str, season: int | None = None):
    code = code.upper()
    d_all = raw_df[raw_df["driver"] == code].sort_values(["season", "round"], kind="stable")
    if d_all.empty:
        raise HTTPException(status_code=404, detail=f"Driver {code} not found")

    # Summary for every season the driver raced
    seasons = []
    for s, d in d_all.groupby("season"):
        standings = driver_standings(int(s))["standings"]
        position = next(row["position"] for row in standings if row["driver"] == code)
        seasons.append({
            "season": int(s),
            "teams": list(dict.fromkeys(d["team"])),           # in order; more than one if they changed team
            "championship_position": position,                 # Grand Prix points only
            "races": int(len(d)),
            "points": float(d["race_points"].sum()),
            "wins": int(d["winner"].sum()),
            "podiums": int(d["podium"].sum()),
            "poles": int((d["qualifying_position"] == 1).sum()),   # pole = qualified 1st
            "best_finish": to_int(d["race_position"].min()),
            "avg_finish": mean_or_none(d["race_position"]),
            "avg_grid": avg_grid(d),
            "avg_qualifying": mean_or_none(d["qualifying_position"]),
        })

    # Round-by-round data for one season (default: the driver's latest season)
    selected = season if season is not None else int(d_all["season"].max())
    d = d_all[d_all["season"] == selected]
    if d.empty:
        raise HTTPException(status_code=404, detail=f"Driver {code} did not race in {selected}")

    rounds = [
        {"round": int(r.round), "event": r.event, "team": r.team,
         "qualifying_position": to_int(r.qualifying_position), "grid_position": to_int(r.grid_position),
         "position": to_int(r.race_position), "points": float(r.race_points), "cumulative_points": float(c)}
        for r, c in zip(d.itertuples(), d["race_points"].cumsum())
    ]

    return {
        "driver": code,
        "driver_name": d_all["driver_name"].iloc[-1],
        "team": d_all["team"].iloc[-1],
        "note": STANDINGS_NOTE,
        "seasons": seasons,
        "selected_season": selected,
        "rounds": rounds,
    }


# ---------- Step 12: team details across seasons ----------

# Teams that changed name in the dataset (same team, different names over time)
TEAM_LINEAGE = [
    ["AlphaTauri", "RB", "Racing Bulls"],
    ["Alfa Romeo Racing", "Alfa Romeo", "Kick Sauber", "Audi"],
]


def related_team_names(team: str):
    for names in TEAM_LINEAGE:
        if team in names:
            return [n for n in names if n != team]
    return []


@app.get("/teams/{team}")
def team_details(team: str, season: int | None = None):
    # Case-insensitive match on the exact dataset name, e.g. "red bull racing"
    names = {t.lower(): t for t in raw_df["team"].unique()}
    if team.lower() not in names:
        raise HTTPException(status_code=404, detail=f"Team {team} not found")
    team = names[team.lower()]
    t_all = raw_df[raw_df["team"] == team].sort_values(["season", "round"], kind="stable")

    # Summary for every season the team raced under this name
    seasons = []
    for s, t in t_all.groupby("season"):
        standings = team_standings(int(s))["standings"]
        drivers = (
            t.groupby("driver")
            .agg(driver_name=("driver_name", "last"), points=("race_points", "sum"), races=("round", "count"))
            .reset_index()
            .sort_values("points", ascending=False)
        )
        seasons.append({
            "season": int(s),
            "championship_position": next(row["position"] for row in standings if row["team"] == team),
            "points": float(t["race_points"].sum()),
            "wins": int(t["winner"].sum()),
            "podiums": int(t["podium"].sum()),
            "poles": int((t["qualifying_position"] == 1).sum()),
            "drivers": [
                {"driver": r.driver, "driver_name": r.driver_name, "points": float(r.points), "races": int(r.races)}
                for r in drivers.itertuples()
            ],
        })

    # Round-by-round data for one season (default: the team's latest season)
    selected = season if season is not None else int(t_all["season"].max())
    if selected not in set(t_all["season"]):
        raise HTTPException(status_code=404, detail=f"Team {team} did not race in {selected} under this name")

    # Constructor position after each round: cumulative points of every team, ranked
    # (tie-break: wins, then podiums, as in the standings)
    s_df = raw_df[raw_df["season"] == selected]
    per_round = (
        s_df.groupby(["round", "team"])[["race_points", "winner", "podium"]].sum()
        .unstack(fill_value=0).cumsum()
    )
    rounds = []
    team_round = t_all[t_all["season"] == selected].groupby("round")
    for rnd, t in team_round:
        table = pd.DataFrame({
            "points": per_round["race_points"].loc[rnd],
            "wins": per_round["winner"].loc[rnd],
            "podiums": per_round["podium"].loc[rnd],
        }).sort_values(["points", "wins", "podiums"], ascending=False)
        rounds.append({
            "round": int(rnd),
            "event": t["event"].iloc[0],
            "points": float(t["race_points"].sum()),
            "cumulative_points": float(per_round["race_points"].loc[rnd, team]),
            "position_after_round": int(list(table.index).index(team) + 1),
        })

    return {
        "team": team,
        "related_names": related_team_names(team),
        "note": STANDINGS_NOTE,
        "seasons": seasons,
        "selected_season": selected,
        "rounds": rounds,
    }


# ---------- Step 13: model information for the Prediction insights screen ----------

TEST_RESULTS_PATH = BASE_DIR / "outputs" / "test_2025_model_comparison.csv"

# Permutation importance order (drop in ROC-AUC when shuffled), most important first, per model.
# Read from outputs/figures/feature_importance.png (ml/model_training.ipynb); the notebook saves it only as a figure.
# The top 4 are the same for both models; the rest have very small or zero (podium: slightly negative) effect.
FEATURE_IMPORTANCE_ORDER = {
    "winner": ["qualifying_position", "grid_position", "recent_avg_finish", "previous_finish",
               "constructor_points_before", "driver_points_before", "no_recent_history", "no_previous_finish"],
    "podium": ["qualifying_position", "grid_position", "recent_avg_finish", "previous_finish",
               "no_recent_history", "no_previous_finish", "driver_points_before", "constructor_points_before"],
}


def load_test_results():
    """2025 test results of the deployed model types and the grid baseline, from the notebook output."""
    if not TEST_RESULTS_PATH.exists():
        return None
    df = pd.read_csv(TEST_RESULTS_PATH)
    wanted = {
        "winner": [winner_bundle["model_name"], "Grid-position baseline"],
        "podium": [podium_bundle["model_name"], "Grid-position baseline"],
    }
    results = {}
    for target, models in wanted.items():
        rows = df[(df["Target"].str.lower() == target) & (df["Model"].isin(models))]
        results[target] = [
            {
                "model": r["Model"],
                "metric": "top-1 winner hit rate" if target == "winner" else "top-3 podium precision",
                "correct": r["Correct / total"],
                "rate": round(float(r["Race-level (top-k)"]), 3),
                "roc_auc": None if pd.isna(r["ROC-AUC"]) else round(float(r["ROC-AUC"]), 3),
            }
            for _, r in rows.iterrows()
        ]
    return results


TEST_RESULTS = load_test_results()

# Qualifying models: permutation importance on 2025 (ml/qualifying_models.ipynb, section 12),
# most important first; features after these had (almost) no effect.
QUALI_FEATURE_IMPORTANCE_ORDER = {
    "pole": ["recent_avg_quali", "driver_points_before", "circuit_avg_quali", "previous_quali",
             "constructor_points_before"],
    "top10": ["recent_avg_quali", "circuit_avg_quali", "no_recent_history", "no_previous_finish",
              "driver_points_before"],
}
QUALI_TEST_FILES = {
    "test_2025": BASE_DIR / "outputs" / "test_2025_quali_model_comparison.csv",
    "test_2026_unseen": BASE_DIR / "outputs" / "test_2026_quali_unseen_season.csv",
}


def load_quali_test_results(path):
    """Test results of the deployed qualifying model type and the previous-race baseline."""
    if not path.exists():
        return None
    df = pd.read_csv(path)
    results = {}
    for target, label, bundle, metric in (("pole", "Pole position", pole_bundle, "top-1 pole hit rate"),
                                          ("top10", "Top 10", top10_bundle, "top-10 precision")):
        rows = df[(df["Target"] == label) & (df["Model"].isin([bundle["model_name"], "Previous-race baseline"]))]
        results[target] = [
            {
                "model": r["Model"],
                "metric": metric,
                "correct": r["Correct / total"],
                "rate": round(float(r["Race-level (top-k)"]), 3),
                "roc_auc": None if pd.isna(r.get("ROC-AUC")) else round(float(r["ROC-AUC"]), 3),
            }
            for _, r in rows.iterrows()
        ]
    return results


QUALI_TEST_RESULTS = {name: load_quali_test_results(path) for name, path in QUALI_TEST_FILES.items()}


@app.get("/model/info")
def model_info():
    return {
        "winner_model": winner_bundle["model_name"],
        "podium_model": podium_bundle["model_name"],
        "trained_seasons": [int(s) for s in winner_bundle["trained_seasons"]],
        "features": winner_bundle["features"],
        "feature_importance_order": FEATURE_IMPORTANCE_ORDER,
        "test_2025": TEST_RESULTS,
        "test_note": (
            "Test results come from models trained on 2021-2024 and tested on the 24 races of 2025. "
            "The deployed models were then retrained on 2021-2025 with the same settings."
        ),
        "disclaimer": "Predictions are estimates based on 2021-2025 results, not guarantees.",
        # Feature 1: qualifying models (predictions made before qualifying)
        "qualifying": {
            "pole_model": pole_bundle["model_name"],
            "top10_model": top10_bundle["model_name"],
            "trained_seasons": [int(s) for s in pole_bundle["trained_seasons"]],
            "features": pole_bundle["features"],
            "feature_importance_order": QUALI_FEATURE_IMPORTANCE_ORDER,
            **QUALI_TEST_RESULTS,
            "test_note": (
                "Tested on 2025 (models trained on 2021-2024) and on the unseen 2026 season (deployed models). "
                "Baseline: the order of the previous race's qualifying. Pole position is hard to predict before "
                "qualifying; the top-10 prediction is more reliable."
            ),
        },
    }


# ---------- Step 14: prediction history ----------

def utc_iso(dt):
    """ISO time in UTC. SQLite returns times without a timezone, PostgreSQL with one; both are UTC here."""
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.isoformat()

def save_prediction(season, round_number, event, drivers, source="before_race"):
    """Store a pre-race prediction exactly as it was shown. It is never recalculated later."""
    seasons = [int(s) for s in winner_bundle["trained_seasons"]]
    with SessionLocal() as session:
        prediction = Prediction(
            season=season, round=round_number, event=event,
            created_at=datetime.now(timezone.utc),
            winner_model=winner_bundle["model_name"], podium_model=podium_bundle["model_name"],
            trained_seasons=f"{min(seasons)}-{max(seasons)}",
            source=source,
            unseen_season=season not in TRAINED_SEASONS,
            entries=[
                PredictionEntry(
                    rank=d["rank"], driver=d["driver"], driver_name=d["driver_name"], team=d["team"],
                    grid_position=d["grid_position"], qualifying_position=d["qualifying_position"],
                    winner_chance=d["winner_chance"], podium_chance=d["podium_chance"],
                )
                for d in drivers
            ],
        )
        session.add(prediction)
        session.commit()
        return {"id": prediction.id, "created_at": utc_iso(prediction.created_at)}


def pre_race_features(season, round_number):
    """Features for one race using only what was known before it: all earlier races, plus this
    race's entry list, qualifying and grid. Its own results are removed (NaN), exactly like a
    race sent to POST /predict/upcoming."""
    earlier = raw_df[(raw_df["season"] < season) | ((raw_df["season"] == season) & (raw_df["round"] < round_number))]
    race = raw_df[(raw_df["season"] == season) & (raw_df["round"] == round_number)].copy()
    race[["race_position", "race_points", "winner", "podium"]] = np.nan
    combined = build_features(pd.concat([earlier, race], ignore_index=True))
    return combined[(combined["season"] == season) & (combined["round"] == round_number)]


def save_missing_predictions():
    """Step 0.3: every race of a season the models never saw (e.g. 2026) gets one saved pre-race
    prediction. Runs at startup, so races added to the database later are covered automatically.
    Races that already have a saved prediction (e.g. sent before the race) are left unchanged."""
    unseen = raw_df[~raw_df["season"].isin(TRAINED_SEASONS)][["season", "round", "event"]].drop_duplicates()
    with SessionLocal() as session:
        done = set(session.execute(select(Prediction.season, Prediction.round)).all())
    added = 0
    for r in unseen.itertuples():
        if (int(r.season), int(r.round)) in done:
            continue
        drivers = rank_drivers(pre_race_features(r.season, r.round))
        save_prediction(int(r.season), int(r.round), r.event, drivers, source="backfilled")
        added += 1
    if added:
        print(f"Saved {added} pre-race predictions for unseen-season races")


save_missing_predictions()


@app.get("/predictions/history/{season}")
def prediction_history(season: int):
    """Saved pre-race predictions of a season, next to the actual results once they are in the database.
    If a race was predicted more than once, the latest saved prediction is used."""
    with SessionLocal() as session:
        saved = session.scalars(
            select(Prediction)
            .where(Prediction.season == season)
            .options(selectinload(Prediction.entries))
            .order_by(Prediction.round, Prediction.created_at)
        ).all()

        latest = {}
        for p in saved:
            latest[p.round] = p          # later predictions of the same round replace earlier ones

        races = []
        for rnd, p in sorted(latest.items()):
            entries = list(p.entries)
            predicted_winner = entries[0]                                       # highest winner chance
            predicted_podium = sorted(entries, key=lambda e: e.podium_chance, reverse=True)[:3]

            actual = raw_df[(raw_df["season"] == season) & (raw_df["round"] == rnd)]
            if actual.empty:
                result = None                                                   # race not run / not loaded yet
            else:
                actual_winner = actual.loc[actual["winner"] == 1, "driver"].tolist()
                actual_podium = set(actual.loc[actual["podium"] == 1, "driver"])
                result = {
                    "actual_winner": actual_winner[0] if actual_winner else None,
                    "actual_podium": sorted(actual_podium),
                    "winner_correct": predicted_winner.driver in actual_winner,
                    "podium_hits": sum(e.driver in actual_podium for e in predicted_podium),
                }

            races.append({
                "round": rnd,
                "event": p.event,
                "predicted_at": utc_iso(p.created_at),
                "winner_model": p.winner_model,
                "podium_model": p.podium_model,
                "trained_seasons": p.trained_seasons,
                "source": p.source,                     # "before_race" or "backfilled" (Step 0.3)
                "unseen_season": p.unseen_season,
                "times_predicted": sum(1 for q in saved if q.round == rnd),
                "predicted_winner": {"driver": predicted_winner.driver, "driver_name": predicted_winner.driver_name,
                                     "winner_chance": predicted_winner.winner_chance},
                "predicted_podium": [{"driver": e.driver, "driver_name": e.driver_name,
                                      "podium_chance": e.podium_chance} for e in predicted_podium],
                "result": result,
            })

    finished = [r for r in races if r["result"] is not None]
    return {
        "season": season,
        "unseen_season": season not in TRAINED_SEASONS,
        "races": races,
        "summary": {
            "races_predicted": len(races),
            "races_with_result": len(finished),
            "winner_correct": sum(r["result"]["winner_correct"] for r in finished),
            "podium_hits": sum(r["result"]["podium_hits"] for r in finished),
            "podium_possible": 3 * len(finished),
        },
        "note": ("Each prediction is stored once and never recalculated. Predictions for an unseen season "
                 "use only information available before each race (earlier results, qualifying and grid); "
                 "'backfilled' ones were generated after the race from that pre-race information."),
    }


# ---------- Feature 2: Fantasy Mode ----------
# Single player: pick 5 drivers + 1 constructor within the budget for a race, see predicted
# points from the models, get scored after the real race. Rules and formulas are in fantasy.py.
# Only seasons the models never saw in training (2026 onwards) are playable, so the predicted
# points are a fair estimate.
#   - "replay" races: already in the database with results; the results stay hidden until the
#     team is saved, and saving locks the team (one try per race).
#   - "live" race: the next race in race_schedule that is not in the database yet; picks can be
#     changed until the race start time and are scored once the results are added.


def now_utc():
    return datetime.now(timezone.utc)


def as_utc(dt):
    """SQLite drops the timezone; all stored times are UTC."""
    if dt is None:
        return None
    return dt.replace(tzinfo=timezone.utc) if dt.tzinfo is None else dt


def load_schedule():
    with SessionLocal() as session:
        rows = session.execute(select(RaceSchedule)).scalars().all()
        return {(r.season, r.round): (r.event, as_utc(r.start_time)) for r in rows}


def fantasy_seasons():
    db_seasons = {int(s) for s in raw_df["season"].unique()}
    sched = {s for s, _ in load_schedule()}
    return sorted(s for s in db_seasons | sched if s not in TRAINED_SEASONS)


def live_race(season):
    """The next race of a season that is in the schedule but not in the database yet (or None)."""
    done = sorted(int(r) for r in raw_df.loc[raw_df["season"] == season, "round"].unique())
    next_round = (done[-1] + 1) if done else 1
    if done != list(range(1, next_round)):
        return None
    entry = load_schedule().get((season, next_round))
    if entry is None:
        return None
    return {"round": next_round, "event": entry[0], "start_time": entry[1]}


def race_in_db(season, round_number):
    return bool(((raw_df["season"] == season) & (raw_df["round"] == round_number)).any())


def previous_season_points(season):
    prev = raw_df[raw_df["season"] == season - 1]
    return prev.groupby("driver")["race_points"].sum().to_dict(), prev.groupby("team")["race_points"].sum().to_dict()


def next_race_rows(season, round_number, event):
    """Pre-qualifying features for a race that is not in the database yet, with the line-up of the
    latest race in the database (the real line-up is not known in advance)."""
    last = raw_df[raw_df["season"] == raw_df["season"].max()]
    last = last[last["round"] == last["round"].max()]
    new_rows = last[["driver", "driver_name", "team"]].assign(
        season=season, round=round_number, event=event, grid_position=np.nan, race_position=np.nan,
        race_points=np.nan, winner=np.nan, podium=np.nan, qualifying_position=np.nan)
    combined = build_quali_features(pd.concat([raw_df, new_rows], ignore_index=True))
    return combined[(combined["season"] == season) & (combined["round"] == round_number)]


@app.get("/upcoming")
def upcoming_race():
    """The next race of the calendar that has no result yet, with its prediction:
    before qualifying the pole/top-10 chances, after qualifying the saved winner/podium prediction.
    race = null when the calendar has no next race (e.g. between two seasons)."""
    seasons = sorted({s for s, _ in load_schedule() if s >= int(raw_df["season"].max())})
    live = next(((s, r) for s in seasons if (r := live_race(s))), None)
    if live is None:
        return {"race": None}
    season, race = live
    with SessionLocal() as session:
        saved = session.scalars(
            select(Prediction).options(selectinload(Prediction.entries))
            .where(Prediction.season == season, Prediction.round == race["round"])
            .order_by(Prediction.created_at.desc()).limit(1)
        ).first()
        winner = None if saved is None else {
            "predicted_at": utc_iso(saved.created_at),
            "drivers": [{"rank": e.rank, "driver": e.driver, "driver_name": e.driver_name, "team": e.team,
                         "qualifying_position": e.qualifying_position, "winner_chance": e.winner_chance,
                         "podium_chance": e.podium_chance} for e in saved.entries],
        }
    return {
        "race": {"season": season, "round": race["round"], "event": race["event"],
                 "start_time": utc_iso(race["start_time"]), "started": now_utc() >= race["start_time"]},
        "stage": "after_qualifying" if winner else "before_qualifying",
        "qualifying_prediction": rank_qualifying(next_race_rows(season, race["round"], race["event"])),
        "race_prediction": winner,
        "note": ("Before qualifying, the line-up of the latest race is used. After qualifying, the qualifying "
                 "order is used as the grid, because grid penalties are only known at the race."),
    }


@lru_cache(maxsize=256)
def fantasy_market(season, round_number):
    """Prices, predicted points, reasons and the suggested team for one race (no results).
    Cached: it only depends on the loaded data (the cache is emptied when refresh_data reloads it)."""
    if race_in_db(season, round_number):
        mode = "replay"
        race = features_df[(features_df["season"] == season) & (features_df["round"] == round_number)]
        event = race["event"].iloc[0]
        preds = rank_drivers(race)
        order = sorted(preds, key=lambda d: (-d["podium_chance"], -d["winner_chance"], d["driver"]))
        stage = "after_qualifying"
    else:
        live = live_race(season)
        if live is None or live["round"] != round_number:
            raise HTTPException(status_code=404, detail=f"Season {season}, round {round_number} is not open in Fantasy Mode")
        mode, event = "live", live["event"]
        preds = rank_qualifying(next_race_rows(season, round_number, event))
        order = sorted(preds, key=lambda d: (-d["top10_chance"], -d["pole_chance"], d["driver"]))
        stage = "before_qualifying"

    # Points before this race (the price basis); before round 1, last season's points
    if round_number == 1:
        drv_pts, team_pts = previous_season_points(season)
    else:
        drv_pts = {d["driver"]: d["inputs"]["driver_points_before"] or 0 for d in preds}
        team_pts = {d["team"]: d["inputs"]["constructor_points_before"] or 0 for d in preds}
    teams_in_race = sorted({d["team"] for d in preds})
    driver_leader = max([drv_pts.get(d["driver"], 0) for d in preds] + [0])
    team_leader = max([team_pts.get(t, 0) for t in teams_in_race] + [0])

    drivers = []
    for place, d in enumerate(order, start=1):
        grid = d["inputs"].get("grid_position") if stage == "after_qualifying" else None
        drivers.append({
            "driver": d["driver"],
            "driver_name": d["driver_name"],
            "team": d["team"],
            "price": fantasy.price_for(drv_pts.get(d["driver"], 0), driver_leader),
            "points_before": round(float(drv_pts.get(d["driver"], 0)), 1),
            "predicted_place": place,
            "predicted_points": fantasy.predicted_score(place, grid),
            "reason": (fantasy.reason_after_qualifying(d["inputs"]) if stage == "after_qualifying"
                       else fantasy.reason_before_qualifying(d["inputs"])),
        })
    constructors = []
    for t in teams_in_race:
        members = [d for d in drivers if d["team"] == t]
        constructors.append({
            "team": t,
            "price": fantasy.price_for(team_pts.get(t, 0), team_leader),
            "points_before": round(float(team_pts.get(t, 0)), 1),
            "drivers": [d["driver"] for d in members],
            "predicted_points": sum(d["predicted_points"] for d in members),
        })
    constructors.sort(key=lambda c: (-c["predicted_points"], c["team"]))
    return {
        "season": season,
        "round": round_number,
        "event": event,
        "mode": mode,
        "prediction_stage": stage,
        "budget": fantasy.BUDGET,
        "drivers": drivers,
        "constructors": constructors,
        "suggested_team": fantasy.suggest_team(drivers, constructors),
    }


def market_for(season, round_number):
    if season not in fantasy_seasons():
        raise HTTPException(status_code=404, detail=f"Fantasy Mode is not available for {season}")
    return fantasy_market(season, round_number)


def race_start(season, round_number):
    entry = load_schedule().get((season, round_number))
    return entry[1] if entry else None


def actual_scores(season, round_number):
    """Real fantasy points per driver, and each driver's team, for a race with results."""
    race = raw_df[(raw_df["season"] == season) & (raw_df["round"] == round_number)]
    field = len(race)
    scores, teams = {}, {}
    for r in race.itertuples():
        sc = fantasy.driver_score(to_int(r.race_position), to_int(r.grid_position), field)
        sc.update(finish=to_int(r.race_position), grid=to_int(r.grid_position))
        scores[r.driver] = sc
        teams[r.driver] = r.team
    return scores, teams


def score_team(drivers, constructor, scores, teams):
    driver_pts = sum(scores.get(d, {"points": 0})["points"] for d in drivers)
    cons_pts = sum(sc["points"] for d, sc in scores.items() if teams[d] == constructor)
    return driver_pts, cons_pts


def team_locked(team):
    if team.mode == "replay":
        return team.locked_at is not None
    start = race_start(team.season, team.round)
    return start is not None and now_utc() >= start


def ensure_score(session, team):
    """Store the team's real points once the race result is in the database (never recalculated)."""
    if team.score is not None or not race_in_db(team.season, team.round) or not team_locked(team):
        return team.score
    scores, teams = actual_scores(team.season, team.round)
    drivers = [p.code for p in team.picks if p.kind == "driver"]
    constructor = next(p.code for p in team.picks if p.kind == "constructor")
    d_pts, c_pts = score_team(drivers, constructor, scores, teams)
    sugg = market_for(team.season, team.round)["suggested_team"]
    s_pts = sum(score_team(sugg["drivers"], sugg["constructor"], scores, teams)) if sugg else 0
    team.score = RaceScore(driver_points=d_pts, constructor_points=c_pts, total_points=d_pts + c_pts,
                           suggested_points=s_pts, scored_at=now_utc())
    session.commit()
    return team.score


def find_team(session, user_id, season, round_number):
    return session.execute(
        select(FantasyTeam).options(selectinload(FantasyTeam.picks), selectinload(FantasyTeam.score))
        .where(FantasyTeam.user_id == user_id, FantasyTeam.season == season, FantasyTeam.round == round_number)
    ).scalar_one_or_none()


def team_status(team, market_open):
    if team is None:
        return "open" if market_open else "missed"
    if team.score is not None:
        return "scored"
    return "locked" if team_locked(team) else "saved"


def latest_team(session, user_id, season, before_round=None):
    """The user's saved team with the highest round of a season (only rounds before before_round, if given)."""
    q = (select(FantasyTeam).options(selectinload(FantasyTeam.picks))
         .where(FantasyTeam.user_id == user_id, FantasyTeam.season == season))
    if before_round is not None:
        q = q.where(FantasyTeam.round < before_round)
    return session.execute(q.order_by(FantasyTeam.round.desc()).limit(1)).scalar_one_or_none()


def carried_team(session, user_id, market):
    """The team to start a race with: the picks of the closest earlier saved race (None if there is none).
    Only a starting point: nothing is saved, and it can be over the budget because prices change every race."""
    team = latest_team(session, user_id, market["season"], before_round=market["round"])
    if team is None:
        return None
    price = {d["driver"]: d["price"] for d in market["drivers"]}
    cons_price = {c["team"]: c["price"] for c in market["constructors"]}
    saved = [p.code for p in team.picks if p.kind == "driver"]
    constructor = next(p.code for p in team.picks if p.kind == "constructor")
    drivers = [d for d in saved if d in price]
    cost = sum(price[d] for d in drivers) + cons_price.get(constructor, 0)
    return {
        "from_round": team.round,
        "drivers": drivers,
        "constructor": constructor if constructor in cons_price else None,
        "not_racing": [d for d in saved if d not in price],  # e.g. replaced during the season
        "cost": round(cost, 1),
    }


def race_view(session, user, season, round_number):
    """Everything the Fantasy race screen needs. Results only after the team is locked."""
    market = market_for(season, round_number)
    start = race_start(season, round_number)
    market_open = market["mode"] == "replay" or start is None or now_utc() < start
    team = find_team(session, user["id"], season, round_number)
    if team is not None:
        ensure_score(session, team)
    view = dict(market, start_time=utc_iso(start) if start else None, open=market_open,
                status=team_status(team, market_open), team=None, result=None, carried_team=None)
    if team is None:
        if market_open:
            view["carried_team"] = carried_team(session, user["id"], market)
        return view
    price = {d["driver"]: d for d in market["drivers"]}
    drivers = [p.code for p in team.picks if p.kind == "driver"]
    constructor = next(p.code for p in team.picks if p.kind == "constructor")
    view["team"] = {
        "drivers": drivers,
        "constructor": constructor,
        "budget_used": team.budget_used,
        "predicted_points": sum(price[d]["predicted_points"] for d in drivers if d in price)
        + next((c["predicted_points"] for c in market["constructors"] if c["team"] == constructor), 0),
        "mode": team.mode,
        "locked": team_locked(team),
        "saved_at": utc_iso(as_utc(team.updated_at)),
    }
    if team.score is not None:
        scores, teams = actual_scores(season, round_number)
        sugg = market["suggested_team"]
        view["result"] = {
            "total_points": team.score.total_points,
            "driver_points": team.score.driver_points,
            "constructor_points": team.score.constructor_points,
            "suggested_points": team.score.suggested_points,
            "drivers": [
                dict(driver=d, **scores.get(d, {"finish": None, "grid": None, "finish_points": 0,
                                                "places_gained": 0, "points": 0}))
                for d in drivers
            ],
            "suggested_team": sugg,
        }
    return view


@app.get("/fantasy/rules")
def fantasy_rules():
    """Rules, price formula and scoring guide (no login needed)."""
    return dict(fantasy.RULES, seasons=fantasy_seasons())


@app.get("/fantasy/me")
def fantasy_me(user: dict = Depends(current_user)):
    return {"uid": user["uid"], "email": user["email"]}


@app.get("/fantasy/{season}")
def fantasy_season(season: int, user: dict = Depends(current_user)):
    """The user's Fantasy season: one row per race (status, points, suggested team's points) and totals."""
    if season not in fantasy_seasons():
        raise HTTPException(status_code=404, detail=f"Fantasy Mode is not available for {season}")
    races = (raw_df[raw_df["season"] == season][["round", "event"]].drop_duplicates()
             .sort_values("round").itertuples(index=False))
    rows = [{"round": int(r.round), "event": r.event, "mode": "replay", "start_time": None} for r in races]
    live = live_race(season)
    if live:
        rows.append({"round": live["round"], "event": live["event"], "mode": "live",
                     "start_time": utc_iso(live["start_time"])})
    out, total, sugg_total, played = [], 0, 0, 0
    with SessionLocal() as session:
        for r in rows:
            team = find_team(session, user["id"], season, r["round"])
            if team is not None:
                ensure_score(session, team)
            start = race_start(season, r["round"])
            market_open = r["mode"] == "replay" or start is None or now_utc() < start
            score = team.score if team is not None else None
            if score is not None:
                total += score.total_points
                sugg_total += score.suggested_points
                played += 1
            out.append(dict(r, status=team_status(team, market_open),
                            points=score.total_points if score else None,
                            suggested_points=score.suggested_points if score else None))
        current = latest_team(session, user["id"], season)
        current_team = None
        if current is not None:
            current_team = {
                "round": current.round,
                "drivers": [p.code for p in current.picks if p.kind == "driver"],
                "constructor": next(p.code for p in current.picks if p.kind == "constructor"),
            }
    # Next race to play: the first open one after the latest saved team, otherwise the first open one
    open_rounds = [r["round"] for r in out if r["status"] == "open"]
    after = [r for r in open_rounds if current_team and r > current_team["round"]]
    return {
        "season": season,
        "races": out,
        "current_team": current_team,
        "next_round": (after or open_rounds or [None])[0],
        "summary": {"races_scored": played, "total_points": total, "suggested_total_points": sugg_total},
    }


@app.get("/fantasy/{season}/{round_number}")
def fantasy_race(season: int, round_number: int, user: dict = Depends(current_user)):
    with SessionLocal() as session:
        return race_view(session, user, season, round_number)


class FantasyTeamIn(BaseModel):
    drivers: list[str] = Field(min_length=fantasy.TEAM_DRIVERS, max_length=fantasy.TEAM_DRIVERS)
    constructor: str


@app.put("/fantasy/{season}/{round_number}/team")
def save_fantasy_team(season: int, round_number: int, team_in: FantasyTeamIn, user: dict = Depends(current_user)):
    """Save (or, for a live race before the start, change) the user's team.
    Replay races lock when saved and are scored straight away."""
    market = market_for(season, round_number)
    codes = [c.strip().upper() for c in team_in.drivers]
    if len(set(codes)) != len(codes):
        raise HTTPException(status_code=400, detail="Pick 5 different drivers")
    by_code = {d["driver"]: d for d in market["drivers"]}
    unknown = [c for c in codes if c not in by_code]
    if unknown:
        raise HTTPException(status_code=400, detail=f"Not in this race: {', '.join(unknown)}")
    con = next((c for c in market["constructors"] if c["team"].lower() == team_in.constructor.strip().lower()), None)
    if con is None:
        raise HTTPException(status_code=400, detail=f"Unknown constructor for this race: {team_in.constructor}")
    cost = round(sum(by_code[c]["price"] for c in codes) + con["price"], 1)
    if cost > market["budget"] + 1e-9:
        raise HTTPException(status_code=400, detail=f"Team costs ${cost:g}M, over the ${market['budget']:g}M budget")

    start = race_start(season, round_number)
    now = now_utc()
    if market["mode"] == "live" and start is not None and now >= start:
        raise HTTPException(status_code=409, detail="Picks are locked: the race has started")
    with SessionLocal() as session:
        team = find_team(session, user["id"], season, round_number)
        if team is not None and team_locked(team):
            raise HTTPException(status_code=409, detail="Your team for this race is locked")
        if team is None:
            team = FantasyTeam(user_id=user["id"], season=season, round=round_number, mode=market["mode"],
                               created_at=now)
            session.add(team)
        team.budget_used = cost
        team.updated_at = now
        team.picks = (
            [TeamPick(kind="driver", code=c, price=by_code[c]["price"]) for c in codes]
            + [TeamPick(kind="constructor", code=con["team"], price=con["price"])]
        )
        if market["mode"] == "replay":
            team.locked_at = now
        session.commit()
        return race_view(session, user, season, round_number)

