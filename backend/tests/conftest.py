# Shared test setup (Step 2, part 1: backend unit tests).
# Run from the backend folder:  python -m pytest
#
# The tests never touch the real database: before main.py is imported, DATABASE_URL
# points to a temporary copy of data/pole_position.db. A final check confirms the
# real database file is unchanged.

import hashlib
import os
import shutil
import sys
import tempfile
from pathlib import Path

import pytest

BACKEND_DIR = Path(__file__).resolve().parents[1]
ROOT_DIR = BACKEND_DIR.parent
REAL_DB = ROOT_DIR / "data" / "pole_position.db"

sys.path.insert(0, str(BACKEND_DIR))

_TMP_DIR = Path(tempfile.mkdtemp(prefix="pole_position_tests_"))
TEST_DB = _TMP_DIR / "test.db"
shutil.copy(REAL_DB, TEST_DB)
os.environ["DATABASE_URL"] = f"sqlite:///{TEST_DB.as_posix()}"


def _file_hash(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


_REAL_DB_HASH = _file_hash(REAL_DB)


@pytest.fixture(scope="session")
def main_module():
    import main  # imported only now, so it uses the temporary database
    return main


@pytest.fixture(scope="session")
def client(main_module):
    from fastapi.testclient import TestClient
    with TestClient(main_module.app) as c:
        yield c


@pytest.fixture(scope="session", autouse=True)
def real_database_unchanged():
    yield
    assert _file_hash(REAL_DB) == _REAL_DB_HASH, "The real database was changed by the tests"
