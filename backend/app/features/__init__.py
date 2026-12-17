"""Feature packages. Each one that exposes a `bp` Blueprint is registered by create_app()."""

import importlib
import pkgutil

from flask import Flask


def register_features(app: Flask, package: str = "app.features") -> list[str]:
    """Registers the `bp` of every subpackage of `package`; returns their names.

    A package without `bp` is skipped. An import error is not caught: the app must not start half-wired.
    """
    pkg = importlib.import_module(package)
    registered = []
    for info in sorted(pkgutil.iter_modules(pkg.__path__), key=lambda i: i.name):
        if not info.ispkg:
            continue
        module = importlib.import_module(f"{package}.{info.name}")
        bp = getattr(module, "bp", None)
        if bp is not None:
            app.register_blueprint(bp)
            registered.append(info.name)
    return registered
