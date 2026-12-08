# Login for Fantasy Mode (Feature 2): the app signs in with Firebase Auth and sends the
# Firebase ID token as "Authorization: Bearer <token>". The backend checks the token with
# Google's public keys and finds (or creates) the matching row in the users table.
#
# Settings (environment variables):
#   FIREBASE_PROJECT_ID  - the Firebase project id; required to accept real tokens.
#   FANTASY_DEV_AUTH=1   - LOCAL TESTING ONLY: also accept "dev:<name>" as a token, so the
#                          app can be tested before Firebase is set up. Never set it in deployment.
import os
from datetime import datetime, timezone

from fastapi import Header, HTTPException
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError

from database import SessionLocal
from models import User

_google_request = None


def verify_token(token: str) -> dict:
    """Return {"uid", "email"} for a valid token, otherwise raise 401 (or 503 if login is not set up)."""
    if os.getenv("FANTASY_DEV_AUTH") == "1" and token.startswith("dev:") and len(token) > 4:
        return {"uid": token, "email": None}

    project_id = os.getenv("FIREBASE_PROJECT_ID")
    if not project_id:
        raise HTTPException(status_code=503, detail="Login is not set up on the server (FIREBASE_PROJECT_ID is missing)")

    global _google_request
    from google.auth.transport import requests as google_requests
    from google.oauth2 import id_token
    if _google_request is None:
        _google_request = google_requests.Request()
    try:
        claims = id_token.verify_firebase_token(token, _google_request, audience=project_id)
    except Exception:
        raise HTTPException(status_code=401, detail="Invalid or expired login. Please sign in again.")
    if not claims or not claims.get("sub"):
        raise HTTPException(status_code=401, detail="Invalid login token")
    return {"uid": claims["sub"], "email": claims.get("email")}


def current_user(authorization: str | None = Header(default=None)) -> dict:
    """FastAPI dependency: the signed-in user as {"id", "uid", "email"}."""
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(status_code=401, detail="Please sign in to use Fantasy Mode")
    info = verify_token(authorization[7:].strip())
    with SessionLocal() as session:
        user = session.execute(select(User).where(User.firebase_uid == info["uid"])).scalar_one_or_none()
        if user is None:
            user = User(firebase_uid=info["uid"], email=info["email"], created_at=datetime.now(timezone.utc))
            session.add(user)
            try:
                session.commit()
            except IntegrityError:  # created at the same moment by a parallel request
                session.rollback()
                user = session.execute(select(User).where(User.firebase_uid == info["uid"])).scalar_one()
        elif info["email"] and user.email != info["email"]:
            user.email = info["email"]
            session.commit()
        return {"id": user.id, "uid": user.firebase_uid, "email": user.email}
