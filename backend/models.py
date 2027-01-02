# Database tables (SQLAlchemy models).
# Column types are explicit so the same models work on SQLite and PostgreSQL.

from datetime import datetime
from typing import Optional

from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from database import Base


class RaceResult(Base):
    """One driver in one Grand Prix (same 12 columns as the historical CSV)."""
    __tablename__ = "race_results"
    __table_args__ = (
        # A driver appears only once per race
        UniqueConstraint("season", "round", "driver", name="uq_race_driver"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    season: Mapped[int] = mapped_column(Integer, index=True)
    round: Mapped[int] = mapped_column(Integer)
    event: Mapped[str] = mapped_column(String(100))
    driver: Mapped[str] = mapped_column(String(3), index=True)          # driver code, e.g. NOR
    driver_name: Mapped[str] = mapped_column(String(100))
    team: Mapped[str] = mapped_column(String(100))
    grid_position: Mapped[int | None] = mapped_column(Integer)          # 0 = pit-lane start; NULL = did not start
    race_position: Mapped[int | None] = mapped_column(Integer)          # NULL = did not start
    race_points: Mapped[float] = mapped_column(Float)                   # Grand Prix points only (no sprints)
    winner: Mapped[int] = mapped_column(Integer)                        # 1 / 0
    podium: Mapped[int] = mapped_column(Integer)                        # 1 / 0
    qualifying_position: Mapped[int | None] = mapped_column(Integer)


class Prediction(Base):
    """One saved pre-race prediction for a race (Step 14).
    Saved when it is made, before the race; never recalculated with a newer model."""
    __tablename__ = "predictions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    season: Mapped[int] = mapped_column(Integer, index=True)
    round: Mapped[int] = mapped_column(Integer)
    event: Mapped[str] = mapped_column(String(100))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))   # UTC
    winner_model: Mapped[str] = mapped_column(String(50))                   # model names at the time
    podium_model: Mapped[str] = mapped_column(String(50))
    trained_seasons: Mapped[str] = mapped_column(String(50))                # e.g. "2021-2025"
    # Step 0.3 (2026): how the prediction was made.
    # "before_race" = saved when the race's qualifying data was sent (POST /predict/upcoming);
    # "backfilled"  = generated later, using only pre-race information (earlier rounds + that
    #                 race's qualifying and grid), for races already in the database.
    source: Mapped[str] = mapped_column(String(20), default="before_race")
    unseen_season: Mapped[bool] = mapped_column(Boolean, default=False)     # season not used in training

    entries: Mapped[list["PredictionEntry"]] = relationship(
        back_populates="prediction", cascade="all, delete-orphan", order_by="PredictionEntry.rank"
    )


class PredictionEntry(Base):
    """One driver in a saved prediction."""
    __tablename__ = "prediction_entries"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    prediction_id: Mapped[int] = mapped_column(ForeignKey("predictions.id"), index=True)
    rank: Mapped[int] = mapped_column(Integer)                              # by winner chance
    driver: Mapped[str] = mapped_column(String(3))
    driver_name: Mapped[str] = mapped_column(String(100))
    team: Mapped[str] = mapped_column(String(100))
    grid_position: Mapped[int | None] = mapped_column(Integer)
    qualifying_position: Mapped[int | None] = mapped_column(Integer)
    winner_chance: Mapped[float] = mapped_column(Float)
    podium_chance: Mapped[float] = mapped_column(Float)

    prediction: Mapped[Prediction] = relationship(back_populates="entries")


# ---------- Feature 2: Fantasy Mode ----------
# Login is Firebase Auth only; everything else is stored here, so it can move to
# Cloud SQL PostgreSQL with the rest of the data.

class User(Base):
    """A Fantasy Mode player, identified by their Firebase user id."""
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    firebase_uid: Mapped[str] = mapped_column(String(128), unique=True, index=True)
    email: Mapped[str | None] = mapped_column(String(255))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))  # UTC

    teams: Mapped[list["FantasyTeam"]] = relationship(back_populates="user", cascade="all, delete-orphan")


class FantasyTeam(Base):
    """A user's team for one race: 5 drivers + 1 constructor (rows in team_picks)."""
    __tablename__ = "fantasy_teams"
    __table_args__ = (UniqueConstraint("user_id", "season", "round", name="uq_team_user_race"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    season: Mapped[int] = mapped_column(Integer)
    round: Mapped[int] = mapped_column(Integer)
    # "live" = picked before the race (locks at the race start time);
    # "replay" = picked for a race that already happened (locks when saved)
    mode: Mapped[str] = mapped_column(String(10))
    budget_used: Mapped[float] = mapped_column(Float)                      # $M
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))   # UTC
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    locked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))  # replay: when saved

    user: Mapped[User] = relationship(back_populates="teams")
    picks: Mapped[list["TeamPick"]] = relationship(
        back_populates="team", cascade="all, delete-orphan", order_by="TeamPick.id"
    )
    score: Mapped[Optional["RaceScore"]] = relationship(back_populates="team", cascade="all, delete-orphan")


class TeamPick(Base):
    """One pick in a team, with the price it had for that race."""
    __tablename__ = "team_picks"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    team_id: Mapped[int] = mapped_column(ForeignKey("fantasy_teams.id"), index=True)
    kind: Mapped[str] = mapped_column(String(12))        # "driver" or "constructor"
    code: Mapped[str] = mapped_column(String(100))       # driver code (e.g. NOR) or team name
    price: Mapped[float] = mapped_column(Float)          # $M

    team: Mapped[FantasyTeam] = relationship(back_populates="picks")


class RaceScore(Base):
    """Fantasy points of a team after the real race, and of the suggested team for comparison.
    Calculated once, when the race result is in the database."""
    __tablename__ = "race_scores"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    team_id: Mapped[int] = mapped_column(ForeignKey("fantasy_teams.id"), unique=True)
    driver_points: Mapped[int] = mapped_column(Integer)
    constructor_points: Mapped[int] = mapped_column(Integer)
    total_points: Mapped[int] = mapped_column(Integer)
    suggested_points: Mapped[int] = mapped_column(Integer)   # the suggested team's real points
    scored_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))

    team: Mapped[FantasyTeam] = relationship(back_populates="score")


class RaceSchedule(Base):
    """Race start times (from FastF1's event schedule, load_schedule.py). Live Fantasy picks
    lock at the start time."""
    __tablename__ = "race_schedule"
    __table_args__ = (UniqueConstraint("season", "round", name="uq_schedule_race"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    season: Mapped[int] = mapped_column(Integer, index=True)
    round: Mapped[int] = mapped_column(Integer)
    event: Mapped[str] = mapped_column(String(100))
    start_time: Mapped[datetime] = mapped_column(DateTime(timezone=True))  # race start, UTC


class DataUpdate(Base):
    """One line per automatic data change (update_data.py). The API reloads its data when a new line appears."""
    __tablename__ = "data_updates"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))  # UTC
    what: Mapped[str] = mapped_column(String(20))                          # "race", "correction" or "calendar"
    season: Mapped[int] = mapped_column(Integer)
    round: Mapped[int | None] = mapped_column(Integer)
