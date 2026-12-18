"""Feature packages. Each one that exposes a `bp` Blueprint is registered by create_app()."""

import importlib
import pkgutil

from flask import Flask


def feature_names(package: str = "app.features") -> list[str]:
    """The subpackages of `package`, sorted by name."""
    pkg = importlib.import_module(package)
    return sorted(info.name for info in pkgutil.iter_modules(pkg.__path__) if info.ispkg)


def register_features(app: Flask, package: str = "app.features") -> list[str]:
    """Registers the `bp` of every subpackage of `package`; returns their names.

    A package without `bp` is skipped. An import error is not caught: the app must not start half-wired.
    """
    registered = []
    for name in feature_names(package):
        bp = getattr(importlib.import_module(f"{package}.{name}"), "bp", None)
        if bp is not None:
            app.register_blueprint(bp)
            registered.append(name)
    return registered
