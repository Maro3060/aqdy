"""Builds the PDF of a user's own analysis and counts one export (not committed: the route commits)."""

import uuid

from sqlalchemy import select

from app.core.db import session
from app.core.errors import ApiError
from app.features.chat.models import Analysis, Chat
from app.features.me.services.limits import check_and_count
from app.features.pdf.services.render import render_analysis_pdf


def export_pdf(user_id: str, analysis_id: uuid.UUID, lang: str) -> bytes:
    """404 not_found if the analysis is missing or not the user's; 403 plan_limit_reached if used up."""
    data = session.execute(
        select(Analysis.data)
        .join(Chat, Chat.id == Analysis.chat_id)
        .where(Analysis.id == analysis_id, Chat.user_id == user_id)
    ).scalar_one_or_none()
    if data is None:
        raise ApiError(404, "not_found", "Analysis not found")
    check_and_count(user_id, "export")
    return render_analysis_pdf(data, lang)
