# Step 8: create the database and load the historical CSV into it.
# Run from the backend folder (again whenever the CSV changes):  python create_db.py
# The CSV stays the original source; the race_results table is rebuilt from it.
# Step 0.2 (2026): the 2026 CSV (ml/data_collection_2026.ipynb) is loaded after the
# 2021-2025 CSV. Row order is kept (ids follow the files), which build_features relies on.
# Only race_results is rebuilt, so any future tables (users, fantasy) are kept.

from pathlib import Path

import pandas as pd
from sqlalchemy import func, insert, select

from database import Base, SessionLocal, engine
from models import RaceResult

BASE_DIR = Path(__file__).resolve().parent.parent
CSV_PATHS = [
    BASE_DIR / "data" / "f1_historical_results_2021_2025.csv",   # training data of the models
    BASE_DIR / "data" / "f1_results_2026.csv",                   # unseen season
]

INT_COLUMNS = ["grid_position", "race_position", "qualifying_position"]

df = pd.concat([pd.read_csv(p) for p in CSV_PATHS], ignore_index=True)

# Positions are whole numbers; missing values (did not start) become NULL
rows = df.astype(object).where(df.notna(), None).to_dict(orient="records")
for row in rows:
    for col in INT_COLUMNS:
        if row[col] is not None:
            row[col] = int(row[col])

# Rebuild race_results, then make sure all tables exist
RaceResult.__table__.drop(engine, checkfirst=True)
Base.metadata.create_all(engine)

with SessionLocal() as session:
    session.execute(insert(RaceResult), rows)
    session.commit()

    total = session.scalar(select(func.count()).select_from(RaceResult))
    seasons = session.scalar(select(func.count(func.distinct(RaceResult.season))))
    races = session.scalar(
        select(func.count()).select_from(
            select(RaceResult.season, RaceResult.round).distinct().subquery()
        )
    )

print(f"Database: {engine.url.get_backend_name()} -> {engine.url.database}")
print(f"Rows: {total} | Seasons: {seasons} | Races: {races}")
print("Rows per season:", df.groupby("season").size().to_dict())
