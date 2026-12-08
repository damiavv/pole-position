# Database connection (SQLAlchemy).
# The connection string comes from the DATABASE_URL environment variable.
# Default: local SQLite file data/pole_position.db
# Later (Cloud SQL PostgreSQL) only DATABASE_URL needs to change, e.g.
#   postgresql+psycopg://USER:PASSWORD@HOST:5432/pole_position

import os
from pathlib import Path

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

BASE_DIR = Path(__file__).resolve().parent.parent
DEFAULT_SQLITE_PATH = BASE_DIR / "data" / "pole_position.db"

DATABASE_URL = os.getenv("DATABASE_URL", f"sqlite:///{DEFAULT_SQLITE_PATH.as_posix()}")

# pool_pre_ping: test a pooled connection before use (Cloud SQL closes idle connections)
engine = create_engine(DATABASE_URL, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine)


class Base(DeclarativeBase):
    """Parent class for all database tables (see models.py)."""
    pass
