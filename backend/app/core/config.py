"""Settings read from environment variables (backend/.env locally)."""

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

_ENV_FILE = Path(__file__).resolve().parents[2] / ".env"


def _required(name: str) -> str:
    value = os.environ.get(name, "").strip()
    if not value:
        raise RuntimeError(f"{name} is not set")
    return value


@dataclass(frozen=True)
class Settings:
    database_url: str
    firebase_project_id: str
    firebase_credentials: str | None = None
    testing: bool = False

    @classmethod
    def from_env(cls) -> "Settings":
        # Real environment variables win over backend/.env.
        load_dotenv(_ENV_FILE, override=False)
        return cls(
            database_url=_required("DATABASE_URL"),
            firebase_project_id=_required("FIREBASE_PROJECT_ID"),
            firebase_credentials=os.environ.get("FIREBASE_CREDENTIALS", "").strip() or None,
        )
