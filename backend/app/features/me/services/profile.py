"""The user's profile: create on first call, validate updates, delete, switch plan."""

from sqlalchemy import delete
from sqlalchemy.dialects.postgresql import insert

from app.core.db import session
from app.core.errors import ApiError
from app.features.me.models import User
from app.features.me.services.limits import usage_for

PLANS = ("standard", "pro")
_GENDERS = (None, "male", "female")
_LOCALES = ("en", "ar")
_MAX_NAME = 200


def get_or_create_user(user_id: str, email: str | None) -> User:
    """The user's row, created on the first call with the token's email. Fills a missing email."""
    session.execute(
        insert(User).values(id=user_id, email=email).on_conflict_do_nothing(index_elements=[User.id])
    )
    user = session.get(User, user_id)
    if user.email is None and email:
        user.email = email
    return user


def validate_profile_update(body) -> dict:
    """The fields to change, or 400 validation_failed. Body: any of full_name, gender, age, locale."""
    if not isinstance(body, dict) or not body:
        raise _invalid("Body must be a JSON object with at least one field")
    unknown = set(body) - {"full_name", "gender", "age", "locale"}
    if unknown:
        raise _invalid(f"Unknown fields: {', '.join(sorted(unknown))}")
    if "full_name" in body:
        name = body["full_name"]
        if name is not None and (not isinstance(name, str) or len(name) > _MAX_NAME):
            raise _invalid(f"full_name must be a string of at most {_MAX_NAME} characters, or null")
    if "gender" in body and body["gender"] not in _GENDERS:
        raise _invalid("gender must be male, female or null")
    if "age" in body:
        age = body["age"]
        if age is not None and (type(age) is not int or not 13 <= age <= 120):
            raise _invalid("age must be an integer from 13 to 120, or null")
    if "locale" in body and body["locale"] not in _LOCALES:
        raise _invalid("locale must be en or ar")
    return body


def validate_plan(body) -> str:
    if not isinstance(body, dict) or set(body) != {"plan"} or body["plan"] not in PLANS:
        raise _invalid('Body must be {"plan": "standard" | "pro"}')
    return body["plan"]


def update_profile(user: User, fields: dict) -> None:
    for name, value in fields.items():
        setattr(user, name, value)


def delete_user(user_id: str) -> None:
    """Deletes the user's row; ON DELETE CASCADE removes all their data."""
    session.execute(delete(User).where(User.id == user_id))


def profile_dict(user: User) -> dict:
    """The profile as in docs/api-contract.md (GET /v1/me)."""
    return {
        "uid": user.id,
        "email": user.email,
        "full_name": user.full_name,
        "gender": user.gender,
        "age": user.age,
        "locale": user.locale,
        "plan": user.plan,
        "usage": usage_for(user.id, user.plan),
    }


def _invalid(message: str) -> ApiError:
    return ApiError(400, "validation_failed", message)
