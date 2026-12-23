"""JSON error format: {"error": {"code": ..., "message": ...}} (docs/api-contract.md, Errors)."""

import traceback
from pathlib import Path

from flask import Flask, jsonify
from werkzeug.exceptions import HTTPException


class ApiError(Exception):
    def __init__(self, status: int, code: str, message: str):
        super().__init__(message)
        self.status = status
        self.code = code
        self.message = message


# Werkzeug HTTP errors -> contract code. Other 4xx keep their status with validation_failed.
_HTTP_CODES = {
    401: "unauthorized",
    404: "not_found",
    413: "file_too_large",
    415: "invalid_file_type",
    429: "rate_limited",
}


def _body(status: int, code: str, message: str):
    return jsonify({"error": {"code": code, "message": message}}), status


def register_error_handlers(app: Flask) -> None:
    @app.errorhandler(ApiError)
    def _api_error(e: ApiError):
        return _body(e.status, e.code, e.message)

    @app.errorhandler(HTTPException)
    def _http_error(e: HTTPException):
        status = e.code or 500
        if status >= 500:
            return _body(500, "internal", "Internal server error")
        if status == 405:  # wrong method: the contract has no 405
            status = 404
        return _body(status, _HTTP_CODES.get(status, "validation_failed"), e.name)

    @app.errorhandler(Exception)
    def _unhandled(e: Exception):
        # Never log or return the message: it may hold contract text. Log the type and where it happened.
        where = " <- ".join(
            f"{Path(f.filename).name}:{f.lineno} {f.name}"
            for f in reversed(traceback.extract_tb(e.__traceback__))
        )
        app.logger.error("unhandled %s at %s", type(e).__name__, where)
        return _body(500, "internal", "Internal server error")
