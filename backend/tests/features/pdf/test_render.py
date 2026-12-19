import unicodedata
from io import BytesIO

import pytest
from pypdf import PdfReader
from pypdf.constants import UserAccessPermissions as P

from app.features.pdf.services.labels import enum_label, t
from app.features.pdf.services.render import render_analysis_pdf


def _reader(pdf: bytes) -> PdfReader:
    r = PdfReader(BytesIO(pdf))
    if r.is_encrypted:
        r.decrypt("")
    return r


def _norm(s: str) -> str:
    return unicodedata.normalize("NFKC", s)


def _text(pdf: bytes) -> str:
    r = _reader(pdf)
    return _norm("\n".join(p.extract_text() for p in r.pages))


def _has(text: str, needle: str) -> bool:  # Arabic may extract in visual order
    n = _norm(needle)
    return n in text or n[::-1] in text


def test_returns_pdf_bytes(rental_ar):
    pdf = render_analysis_pdf(rental_ar, "ar")
    assert isinstance(pdf, bytes) and pdf.startswith(b"%PDF-")
    assert len(_reader(pdf).pages) >= 1


def test_arabic_title_and_ar_labels(rental_ar):
    text = _text(render_analysis_pdf(rental_ar, "ar"))
    assert _has(text, "عقد إيجار شقة سكنية")
    assert _has(text, t("ar", "summary"))
    assert _has(text, enum_label("ar", "risk_level", "danger"))


def test_en_labels(service_en):
    text = _text(render_analysis_pdf(service_en, "en"))
    assert "Summary" in text
    assert "Flagged clauses" in text
    assert enum_label("en", "risk_level", "caution") in text
    assert "caution" not in text  # the label is "Caution"; the raw enum never prints


def test_en_labels_over_ar_contract(rental_ar):
    text = _text(render_analysis_pdf(rental_ar, "en"))
    assert "Summary" in text
    assert _has(text, "عقد إيجار شقة سكنية")


def test_empty_lists_render(service_en):
    service_en["flagged_clauses"] = []
    service_en["key_dates"] = []
    text = _text(render_analysis_pdf(service_en, "en"))
    assert t("en", "none_flagged") in text
    assert t("en", "no_dates") in text


def test_favors_index_prints_party_role(service_en):
    service_en["party_balance"]["favors"] = 1
    text = _text(render_analysis_pdf(service_en, "en"))
    assert f"{t('en', 'favors')}: Client" in text


def test_favors_balanced_prints_label(service_en):
    text = _text(render_analysis_pdf(service_en, "en"))
    assert t("en", "balanced") in text


def test_favors_out_of_range_does_not_crash(service_en):
    service_en["party_balance"]["favors"] = 9
    text = _text(render_analysis_pdf(service_en, "en"))
    assert service_en["party_balance"]["reason"][:30] in text
    assert t("en", "balanced") not in text  # printing "balanced" would be false


def test_long_content_breaks_pages(service_en):
    service_en["explanation_md"] = "Para.\n\n" * 400
    service_en["flagged_clauses"][0]["quote"] = "long quote " * 300
    assert len(_reader(render_analysis_pdf(service_en, "en")).pages) > 1


def test_footer_disclaimer(service_en):
    service_en["explanation_md"] = "Para.\n\n" * 200
    r = _reader(render_analysis_pdf(service_en, "en"))
    prefix = " ".join(t("en", "disclaimer").split()[:4])
    for i, page in enumerate(r.pages, start=1):
        text = _norm(page.extract_text())
        assert prefix in text
        assert t("en", "page").format(n=i) in text


def test_characters_missing_from_font_are_dropped(service_en):
    # Tajawal has no emoji: they would print as empty boxes.
    service_en["summary"] = "Check \u26a0\ufe0f this \u2705 clause."
    service_en["explanation_md"] = "- \u26a0\ufe0f Late fee"
    text = _text(render_analysis_pdf(service_en, "en"))
    assert "\u26a0" not in text and "\u2705" not in text
    assert "Check  this  clause." in text
    assert "Late fee" in text


def test_dates_keep_logical_order_in_rtl_lines(rental_ar):
    # The summary and key dates hold 2027-01-31 inside Arabic text; it must not render as 31-01-2027.
    text = _text(render_analysis_pdf(rental_ar, "ar"))
    assert "31-01-2027" not in text
    assert text.count("2027-01-31") >= 2


def test_no_form_fields(rental_ar):
    r = _reader(render_analysis_pdf(rental_ar, "ar"))
    assert "/AcroForm" not in r.trailer["/Root"]
    for page in r.pages:
        for annot in page.get("/Annots") or []:
            assert annot.get_object().get("/Subtype") != "/Widget"


def test_encrypted_print_copy_only(rental_ar):
    r = PdfReader(BytesIO(render_analysis_pdf(rental_ar, "ar")))
    assert r.is_encrypted
    assert r.decrypt("")  # opens without a password
    perms = r.user_access_permissions
    for allowed in (P.PRINT, P.EXTRACT, P.PRINT_TO_REPRESENTATION):
        assert allowed in perms
    for denied in (P.MODIFY, P.ADD_OR_MODIFY, P.FILL_FORM_FIELDS, P.ASSEMBLE_DOC):
        assert denied not in perms


def test_owner_password_random(service_en):
    a = PdfReader(BytesIO(render_analysis_pdf(service_en, "en")))
    b = PdfReader(BytesIO(render_analysis_pdf(service_en, "en")))
    assert a.trailer["/Encrypt"]["/O"] != b.trailer["/Encrypt"]["/O"]
