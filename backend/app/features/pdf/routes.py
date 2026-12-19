"""/v1/analyses/{analysis_id}/pdf (docs/api-contract.md, "Analyses and PDF")."""

import uuid

from flask import Response, g, request

from app.core.auth import require_auth
from app.core.db import session
from app.features.pdf import bp
from app.features.pdf.services.export import export_pdf


def _label_language() -> str:
    """The first supported language in Accept-Language (by weight), matched on the primary tag
    so ar-EG counts as ar. Default en."""
    for tag, _ in request.accept_languages:
        primary = tag.split("-")[0].split("_")[0].lower()
        if primary in ("en", "ar"):
            return primary
    return "en"


@bp.get("/<uuid:analysis_id>/pdf")
@require_auth
def get_pdf(analysis_id: uuid.UUID):
    lang = _label_language()
    pdf = export_pdf(g.user_id, analysis_id, lang)
    session.commit()  # the export counts only once the PDF is built
    return Response(
        pdf,
        mimetype="application/pdf",
        headers={
            "Content-Disposition": f'attachment; filename="aqdy-report-{analysis_id}.pdf"',
            "Cache-Control": "no-store",
        },
    )
