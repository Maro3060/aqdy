"""GET /v1/analyses/{analysis_id}/pdf against docs/api-contract.md ("Analyses and PDF"), on the test database."""

import unicodedata
import uuid
from io import BytesIO

import pytest
from pypdf import PdfReader

from app.features.chat.models import Analysis, Chat, Message
from app.features.me.models import Usage, User
from app.features.me.services.limits import current_period
from app.features.pdf.services.labels import t

UID = "user-1"  # FakeFirebase: "good-token" -> uid user-1


def _add_analysis(db, data: dict, user_id: str = UID) -> uuid.UUID:
    if db.get(User, user_id) is None:
        db.add(User(id=user_id))
        db.flush()
    chat = Chat(user_id=user_id)
    db.add(chat)
    db.flush()
    msg = Message(chat_id=chat.id, role="assistant", kind="analysis")
    db.add(msg)
    db.flush()
    analysis = Analysis(chat_id=chat.id, message_id=msg.id, schema_version="1", prompt_version="1", data=data)
    db.add(analysis)
    db.commit()  # a savepoint: the request's rollback must not undo the setup
    return analysis.id


def _exports(db, user_id: str = UID) -> int:
    db.expire_all()
    row = db.get(Usage, (user_id, current_period()))
    return row.exports if row else 0


def _text(pdf: bytes) -> str:
    r = PdfReader(BytesIO(pdf))
    if r.is_encrypted:
        r.decrypt("")
    return unicodedata.normalize("NFKC", "\n".join(p.extract_text() for p in r.pages))


def _has(text: str, needle: str) -> bool:  # Arabic may extract in visual order
    n = unicodedata.normalize("NFKC", needle)
    return n in text or n[::-1] in text


@pytest.fixture
def get_pdf(client, fake_firebase, auth_header, db):
    def get(analysis_id, lang: str | None = None):
        headers = dict(auth_header)
        if lang is not None:
            headers["Accept-Language"] = lang
        return client.get(f"/v1/analyses/{analysis_id}/pdf", headers=headers)

    return get


def _error_code(resp) -> str:
    return resp.get_json()["error"]["code"]


def test_no_token_is_401(client, fake_firebase):
    resp = client.get(f"/v1/analyses/{uuid.uuid4()}/pdf")
    assert resp.status_code == 401
    assert _error_code(resp) == "unauthorized"


def test_unknown_id_is_404(get_pdf, db):
    resp = get_pdf(uuid.uuid4())
    assert resp.status_code == 404
    assert _error_code(resp) == "not_found"
    assert _exports(db) == 0


def test_malformed_id_is_404(get_pdf, db):
    resp = get_pdf("not-a-uuid")
    assert resp.status_code == 404
    assert _error_code(resp) == "not_found"


def test_other_users_analysis_is_404(get_pdf, db, service_en):
    analysis_id = _add_analysis(db, service_en, user_id="user-2")
    resp = get_pdf(analysis_id)
    assert resp.status_code == 404
    assert _error_code(resp) == "not_found"
    assert _exports(db) == 0
    assert _exports(db, "user-2") == 0


def test_own_analysis_returns_pdf_and_counts_one_export(get_pdf, db, service_en):
    analysis_id = _add_analysis(db, service_en)
    resp = get_pdf(analysis_id, "en")
    assert resp.status_code == 200
    assert resp.mimetype == "application/pdf"
    assert resp.data.startswith(b"%PDF-")
    assert resp.headers["Content-Disposition"].startswith("attachment")
    assert "no-store" in resp.headers["Cache-Control"]
    assert _exports(db) == 1


def test_each_download_counts(get_pdf, db, service_en):
    analysis_id = _add_analysis(db, service_en)
    get_pdf(analysis_id)
    get_pdf(analysis_id)
    assert _exports(db) == 2


def test_arabic_labels_from_accept_language(get_pdf, db, service_en):
    resp = get_pdf(_add_analysis(db, service_en), "ar")
    text = _text(resp.data)
    assert _has(text, t("ar", "summary"))
    assert "Summary" not in text


def test_english_labels_over_arabic_contract(get_pdf, db, rental_ar):
    resp = get_pdf(_add_analysis(db, rental_ar), "en")
    assert "Summary" in _text(resp.data)


def test_region_tag_and_weights_pick_arabic(get_pdf, db, service_en):
    resp = get_pdf(_add_analysis(db, service_en), "ar-EG,en;q=0.5")
    assert _has(_text(resp.data), t("ar", "summary"))


def test_unsupported_language_gives_english(get_pdf, db, rental_ar):
    resp = get_pdf(_add_analysis(db, rental_ar), "fr-FR")
    assert "Summary" in _text(resp.data)


def test_missing_accept_language_gives_english(get_pdf, db, rental_ar):
    resp = get_pdf(_add_analysis(db, rental_ar))
    assert "Summary" in _text(resp.data)


def test_limit_used_up_is_403_and_not_counted(get_pdf, db, app, service_en):
    analysis_id = _add_analysis(db, service_en)
    limit = app.config["SETTINGS"].plan_standard_exports
    db.add(Usage(user_id=UID, period=current_period(), exports=limit))
    db.commit()
    resp = get_pdf(analysis_id)
    assert resp.status_code == 403
    assert _error_code(resp) == "plan_limit_reached"
    assert _exports(db) == limit


def test_render_failure_is_500_and_not_counted(get_pdf, db, monkeypatch, service_en):
    analysis_id = _add_analysis(db, service_en)

    def boom(analysis, lang):
        raise RuntimeError("render failed")

    monkeypatch.setattr("app.features.pdf.services.export.render_analysis_pdf", boom)
    resp = get_pdf(analysis_id)
    assert resp.status_code == 500
    assert _error_code(resp) == "internal"
    assert _exports(db) == 0
