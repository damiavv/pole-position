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
]


def file_name(path):
    return path.strip("/").replace("/", "_").replace("?", "_").replace("=", "_") + ".json"


with TestClient(main.app) as client:
    for p in PATHS:
        r = client.get(p)
        assert r.status_code == 200, (p, r.status_code)
        (OUT / file_name(p)).write_text(json.dumps(r.json(), ensure_ascii=False, indent=1), encoding="utf-8")
        print("saved", file_name(p))
