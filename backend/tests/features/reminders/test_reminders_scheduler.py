"""In-process reminder dispatch loop (R4 Option B)."""

from __future__ import annotations

import logging
import threading

from flask import has_app_context

from app.features.reminders.services import dispatch as dispatch_mod


def test_default_interval_is_five_minutes():
    assert dispatch_mod.DEFAULT_DISPATCH_INTERVAL_SECONDS == 300


def test_loop_runs_dispatch_in_app_context_and_stops(app, monkeypatch):
    ran = threading.Event()
    stop = threading.Event()
    calls = []
    seen = {}

    def fake_dispatch():
        calls.append(1)
        seen["app_context"] = has_app_context()
        seen["thread"] = threading.current_thread().name
        ran.set()
        return 0

    monkeypatch.setattr(dispatch_mod, "dispatch_due_reminders", fake_dispatch)
    thread = dispatch_mod.start_dispatch_loop(app, stop_event=stop)
    assert thread is not None
    try:
        assert ran.wait(2)
        assert seen == {"app_context": True, "thread": "reminders-dispatch"}
        assert thread.daemon is True
    finally:
        stop.set()
        thread.join(timeout=2)

    assert not thread.is_alive()
    assert len(calls) == 1


def test_loop_repeats_at_the_configured_interval(app, monkeypatch):
    stop = threading.Event()
    calls = []
    second_ran = threading.Event()

    def fake_dispatch():
        calls.append(1)
        if len(calls) == 2:
            second_ran.set()
            stop.set()
        return 0

    monkeypatch.setattr(dispatch_mod, "dispatch_due_reminders", fake_dispatch)
    thread = dispatch_mod.start_dispatch_loop(
        app, interval_seconds=0.01, stop_event=stop
    )
    assert thread is not None
    try:
        assert second_ran.wait(2)
        thread.join(timeout=2)
    finally:
        stop.set()
        thread.join(timeout=2)

    assert not thread.is_alive()
    assert len(calls) == 2


def test_second_start_does_not_spawn_another_loop(app, monkeypatch):
    ran = threading.Event()
    stop = threading.Event()
    calls = []

    def fake_dispatch():
        calls.append(1)
        ran.set()
        return 0

    monkeypatch.setattr(dispatch_mod, "dispatch_due_reminders", fake_dispatch)
    first = dispatch_mod.start_dispatch_loop(app, stop_event=stop)
    assert first is not None
    try:
        assert ran.wait(2)
        second = dispatch_mod.start_dispatch_loop(app, stop_event=threading.Event())
        assert second is None
        workers = [t for t in threading.enumerate() if t.name == "reminders-dispatch"]
        assert workers == [first]
        assert len(calls) == 1
    finally:
        stop.set()
        first.join(timeout=2)

    assert not first.is_alive()


def test_failure_is_logged_without_details_and_loop_keeps_running(
    app, monkeypatch, caplog
):
    stop = threading.Event()
    calls = []
    second_ran = threading.Event()

    def fake_dispatch():
        calls.append(1)
        if len(calls) == 1:
            raise RuntimeError("Private reminder name")
        second_ran.set()
        stop.set()
        return 0

    monkeypatch.setattr(dispatch_mod, "dispatch_due_reminders", fake_dispatch)
    with caplog.at_level(logging.ERROR):
        thread = dispatch_mod.start_dispatch_loop(
            app, interval_seconds=0.01, stop_event=stop
        )
        assert thread is not None
        try:
            assert second_ran.wait(2)
            thread.join(timeout=2)
        finally:
            stop.set()
            thread.join(timeout=2)

    assert not thread.is_alive()
    assert len(calls) == 2
    assert "RuntimeError" in caplog.text
    assert "Private reminder name" not in caplog.text
