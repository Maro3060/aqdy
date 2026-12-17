"""Firebase ID token check for /v1 routes."""

import threading
from functools import wraps

import firebase_admin
from firebase_admin import auth as fb_auth
from firebase_admin import credentials
from flask import current_app, g, request

from app.core.errors import ApiError

_APP_NAME = "aqdy"
_lock = threading.Lock()

# Token problems -> 401. Anything else (e.g. fetching Google's certs fails) -> 500.
_TOKEN_ERRORS = (
    fb_auth.InvalidIdTokenError,
    fb_auth.ExpiredIdTokenError,
    fb_auth.RevokedIdTokenError,
    ValueError,
)


def _firebase_app() -> firebase_admin.App:
    with _lock:
        try:
            return firebase_admin.get_app(_APP_NAME)
        except ValueError:
            settings = current_app.config["SETTINGS"]
            cred = (
                credentials.Certificate(settings.firebase_credentials)
                if settings.firebase_credentials
                else None
            )
            return firebase_admin.initialize_app(
                cred, {"projectId": settings.firebase_project_id}, name=_APP_NAME
            )


def _verify(token: str) -> dict:
    return fb_auth.verify_id_token(token, app=_firebase_app())


def _bearer_token() -> str | None:
    scheme, _, token = request.headers.get("Authorization", "").partition(" ")
    token = token.strip()
    if scheme.lower() != "bearer" or not token:
        return None
    return token


def require_auth(view):
    """Sets g.user_id (Firebase uid) and g.token_email, or answers 401 unauthorized."""

    @wraps(view)
    def wrapper(*args, **kwargs):
        token = _bearer_token()
        if token is None:
            raise ApiError(401, "unauthorized", "Invalid or missing token")
        _firebase_app()  # outside the try: a bad credentials file is a 500, not a 401
        try:
            claims = _verify(token)
        except _TOKEN_ERRORS:
            raise ApiError(401, "unauthorized", "Invalid or missing token") from None
        g.user_id = claims["uid"]
        g.token_email = claims.get("email")
        return view(*args, **kwargs)

    return wrapper
