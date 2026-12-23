"""The pdf feature: the analysis report as a flattened, read-only PDF (GET /v1/analyses/{id}/pdf)."""

from flask import Blueprint

bp = Blueprint("pdf", __name__, url_prefix="/v1/analyses")

from app.features.pdf import routes  # noqa: E402,F401  (registers the routes on bp)
