import copy
import json
from pathlib import Path

import pytest

_SAMPLES = Path(__file__).parent / "samples"


def _load(name: str) -> dict:
    return json.loads((_SAMPLES / name).read_text(encoding="utf-8"))


@pytest.fixture
def rental_ar() -> dict:
    return copy.deepcopy(_load("rental_ar.json"))


@pytest.fixture
def service_en() -> dict:
    return copy.deepcopy(_load("service_en.json"))
