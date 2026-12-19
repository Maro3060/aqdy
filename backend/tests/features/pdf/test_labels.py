import pytest

from app.features.pdf.services.labels import _ENUM, enum_label, t

ENUMS = {field: tuple(labels) for field, labels in _ENUM["en"].items()}


def test_every_enum_value_has_en_and_ar_label():
    for field, values in ENUMS.items():
        for v in values:
            for lang in ("en", "ar"):
                label = enum_label(lang, field, v)
                assert isinstance(label, str) and label and label != v  # never the raw enum


def test_enum_values_match_schema():
    assert ENUMS["risk_level"] == ("safe", "caution", "danger")
    assert ENUMS["severity"] == ("low", "medium", "high")
    assert ENUMS["kind"] == ("renewal", "notice", "payment", "end")
    assert set(ENUMS["category"]) == {"payment", "termination", "penalty", "liability", "renewal",
                                      "confidentiality", "non_compete", "jurisdiction", "hidden_fee", "other"}
    assert set(ENUMS["contract_type"]) == {"employment", "rental", "sale", "service", "loan",
                                           "partnership", "nda", "other"}


def test_unknown_lang_raises():
    with pytest.raises(KeyError):
        t("fr", "summary")
