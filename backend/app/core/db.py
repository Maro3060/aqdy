"""SQLAlchemy 2.0 engine, session and declarative Base."""

import importlib
import importlib.util
import pkgutil

from flask import Flask
from sqlalchemy import MetaData, create_engine
from sqlalchemy.orm import DeclarativeBase, Session, scoped_session, sessionmaker

NAMING_CONVENTION = {
    "ix": "ix_%(column_0_label)s",
    "uq": "uq_%(table_name)s_%(column_0_name)s",
    "ck": "ck_%(table_name)s_%(constraint_name)s",
    "fk": "fk_%(table_name)s_%(column_0_name)s_%(referred_table_name)s",
    "pk": "pk_%(table_name)s",
}


class Base(DeclarativeBase):
    metadata = MetaData(naming_convention=NAMING_CONVENTION)


# Unbound until init_db(). Works outside a request too (background jobs): call session.remove() when done.
session: scoped_session[Session] = scoped_session(sessionmaker())


def create_db_engine(url: str, **kwargs):
    """No connection is opened here. Prepared statements are off: Supabase's transaction pooler
    does not support them."""
    return create_engine(url, connect_args={"prepare_threshold": None}, **kwargs)


def init_db(app: Flask) -> None:
    """Builds the engine and binds the session to it."""
    engine = create_db_engine(app.config["SETTINGS"].database_url, pool_pre_ping=True)
    session.remove()  # a session made before (e.g. by an earlier app) would keep its old bind
    session.configure(bind=engine)
    app.extensions["db_engine"] = engine

    @app.teardown_appcontext
    def _remove_session(exc: BaseException | None) -> None:
        session.remove()


def load_all_models(package: str = "app.features") -> None:
    """Imports every <package>.<feature>.models so Base.metadata knows every table."""
    pkg = importlib.import_module(package)
    for info in pkgutil.iter_modules(pkg.__path__):
        if not info.ispkg:
            continue
        name = f"{package}.{info.name}.models"
        if importlib.util.find_spec(name) is not None:
            importlib.import_module(name)
