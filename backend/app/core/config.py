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


def _limit(name: str, default: int | None) -> int | None:
    """A monthly plan limit: a whole number >= 0, or empty for unlimited (None)."""
    raw = os.environ.get(name)
    if raw is None:
        return default
    raw = raw.strip()
    if not raw:
        return None
    if not (raw.isascii() and raw.isdigit()):
        raise RuntimeError(f"{name} must be a whole number >= 0, or empty for unlimited")
    return int(raw)


@dataclass(frozen=True)
class Settings:
    database_url: str
    firebase_project_id: str
    firebase_credentials: str | None = None
    testing: bool = False
    # Monthly plan limits (docs/api-contract.md, Profile: tunable). None = unlimited.
    plan_standard_scans: int | None = 10
    plan_standard_exports: int | None = 5
    plan_pro_scans: int | None = None
    plan_pro_exports: int | None = None

    @classmethod
    def from_env(cls) -> "Settings":
        # Real environment variables win over backend/.env.
        load_dotenv(_ENV_FILE, override=False)
        return cls(
            database_url=_required("DATABASE_URL"),
            firebase_project_id=_required("FIREBASE_PROJECT_ID"),
            firebase_credentials=os.environ.get("FIREBASE_CREDENTIALS", "").strip() or None,
            plan_standard_scans=_limit("PLAN_STANDARD_SCANS", cls.plan_standard_scans),
            plan_standard_exports=_limit("PLAN_STANDARD_EXPORTS", cls.plan_standard_exports),
            plan_pro_scans=_limit("PLAN_PRO_SCANS", cls.plan_pro_scans),
            plan_pro_exports=_limit("PLAN_PRO_EXPORTS", cls.plan_pro_exports),
        )
