from functools import lru_cache
from pathlib import Path

import firebase_admin
from firebase_admin import auth, credentials

from pulse_core.config import get_settings


@lru_cache
def firebase_app():
    settings = get_settings()
    if not settings.firebase_project_id:
        raise RuntimeError("FIREBASE_PROJECT_ID is not configured")
    try:
        return firebase_admin.get_app()
    except ValueError:
        credential = (
            credentials.Certificate(str(Path(settings.firebase_credentials_path)))
            if settings.firebase_credentials_path
            else credentials.ApplicationDefault()
        )
        return firebase_admin.initialize_app(
            credential, {"projectId": settings.firebase_project_id}
        )


def verify_id_token(token: str) -> dict:
    # Revocation check is enabled; callers run this sync SDK function in a worker thread.
    return auth.verify_id_token(token, app=firebase_app(), check_revoked=True)
