import pytest

from app.features.pdf.services.labels import ENUMS, enum_label, t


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


def test_labels_differ_by_lang():
    assert t("en", "summary") == "Summary"
    assert t("ar", "summary") == "الملخص"
    assert enum_label("ar", "risk_level", "danger") == "خطر"


def test_page_label_formats():
    assert t("en", "page").format(n=2) == "Page 2"


def test_unknown_lang_raises():
    with pytest.raises(KeyError):
        t("fr", "summary")
