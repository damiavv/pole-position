# Backend server image for Google Cloud Run (Step 4).
# Built in the cloud by Cloud Build:  gcloud run deploy --source .
# Contains only what the API needs: backend code, saved models, result CSVs (read by
# /model/info) and the data CSVs (for create_db.py). The SQLite file is NOT included;
# on Cloud Run the database is Cloud SQL PostgreSQL (DATABASE_URL).
FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app
COPY backend/requirements.txt backend/requirements.txt
RUN pip install --no-cache-dir -r backend/requirements.txt

COPY backend/ backend/
COPY models/ models/
COPY outputs/ outputs/
COPY data/ data/

WORKDIR /app/backend
# Cloud Run sends requests to the port in $PORT (8080 by default)
CMD exec uvicorn main:app --host 0.0.0.0 --port ${PORT:-8080}
