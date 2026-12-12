"""WSGI application for notes-api (standard library only, no web framework).

Endpoints:
  GET    /healthz            liveness: the process answers HTTP
  GET    /readyz             readiness: storage reachable and warm-up over
  GET    /api/version        APP_VERSION, APP_ENV, hostname, storage kind
  GET    /api/notes          list notes
  POST   /api/notes          create a note: {"text": "..."}
  GET    /api/notes/<id>     read one note
  DELETE /api/notes/<id>     delete one note
  GET    /metrics            Prometheus metrics (requests, durations, storage)
"""
import json
import logging
import os
import re
import socket
import sys
import time
from typing import Callable, Iterable, List, Optional, Tuple

from .config import Settings, load_settings
from .metrics import DEFAULT_DIR, Metrics
from .store import StoreError, make_store

MAX_BODY_BYTES = 16 * 1024
_NOTE_PATH = re.compile(r"^/api/notes/(\d{1,18})$")

log = logging.getLogger("notes_api")

StartResponse = Callable[..., object]
Response = Tuple[int, object, List[Tuple[str, str]]]

_REASONS = {
    200: "OK", 201: "Created", 204: "No Content", 400: "Bad Request", 404: "Not Found",
    405: "Method Not Allowed", 413: "Payload Too Large", 415: "Unsupported Media Type",
    500: "Internal Server Error", 503: "Service Unavailable",
}


class HttpError(Exception):
    def __init__(self, status: int, message: str, headers: Optional[List[Tuple[str, str]]] = None):
        super().__init__(message)
        self.status = status
        self.message = message
        self.headers = headers or []


def configure_logging(level: str) -> None:
    logging.basicConfig(
        stream=sys.stdout,
        level=getattr(logging, level, logging.INFO),
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )


class NotesApp:
    """A callable WSGI application."""

    def __init__(self, settings: Settings, store=None, clock: Callable[[], float] = time.monotonic,
                 metrics: Optional[Metrics] = None):
        self.settings = settings
        self.store = store if store is not None else make_store(settings.database)
        self.clock = clock
        self.metrics = metrics if metrics is not None else Metrics()
        self.started_at = clock()
        self.hostname = socket.gethostname()

    # ---- WSGI entry point -------------------------------------------------
    def __call__(self, environ: dict, start_response: StartResponse) -> Iterable[bytes]:
        method = environ.get("REQUEST_METHOD", "GET").upper()
        path = environ.get("PATH_INFO", "") or "/"
        started = time.perf_counter()
        try:
            status, body, headers = self.dispatch(method, path, environ)
        except HttpError as err:
            status, body, headers = err.status, {"error": err.message}, err.headers
        except StoreError as err:
            log.error("%s %s failed: %s", method, path, err)
            status, body, headers = 503, {"error": "storage unavailable", "detail": str(err)}, []
        except Exception:  # pragma: no cover - last-resort guard
            log.exception("unhandled error on %s %s", method, path)
            status, body, headers = 500, {"error": "internal server error"}, []
        self.metrics.observe(_handler(path), method, status, time.perf_counter() - started)
        return self._respond(start_response, status, body, headers)

    def _respond(self, start_response: StartResponse, status: int, body, headers) -> Iterable[bytes]:
        if isinstance(body, str):  # /metrics: Prometheus text format
            payload = body.encode("utf-8")
            content_type = "text/plain; version=0.0.4; charset=utf-8"
        else:
            payload = b"" if body is None else (json.dumps(body, ensure_ascii=False) + "\n").encode("utf-8")
            content_type = "application/json; charset=utf-8"
        all_headers = [("Cache-Control", "no-store"), ("X-Content-Type-Options", "nosniff")]
        if payload:
            all_headers.append(("Content-Type", content_type))
        if status != 204:  # a 204 response carries no body and no length
            all_headers.append(("Content-Length", str(len(payload))))
        if self.settings.cors_allow_origin:
            all_headers += [
                ("Access-Control-Allow-Origin", self.settings.cors_allow_origin),
                ("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS"),
                ("Access-Control-Allow-Headers", "Content-Type"),
                ("Vary", "Origin"),
            ]
        all_headers += headers
        start_response("%d %s" % (status, _REASONS.get(status, "")), all_headers)
        return [payload]

    # ---- Routing ----------------------------------------------------------
    def dispatch(self, method: str, path: str, environ: dict) -> Response:
        if method == "OPTIONS" and self.settings.cors_allow_origin:
            return 204, None, []
        if path == "/healthz":
            self._allow(method, "GET")
            return 200, {"status": "ok"}, []
        if path == "/readyz":
            self._allow(method, "GET")
            return self.readyz()
        if path == "/api/version":
            self._allow(method, "GET")
            return 200, self.version(), []
        if path == "/metrics":
            self._allow(method, "GET")
            return 200, self.render_metrics(), []
        if path in ("/api/notes", "/api/notes/"):
            self._allow(method, "GET", "POST")
            self._maybe_fail()
            if method == "GET":
                return 200, self.store.list_notes(), []
            note = self.store.add_note(self._note_text(environ))
            log.info("created note id=%s", note["id"])
            return 201, note, [("Location", "/api/notes/%s" % note["id"])]
        match = _NOTE_PATH.match(path)
        if match:
            self._allow(method, "GET", "DELETE")
            self._maybe_fail()
            note_id = int(match.group(1))
            if method == "GET":
                note = self.store.get_note(note_id)
                if note is None:
                    raise HttpError(404, "note %d not found" % note_id)
                return 200, note, []
            if not self.store.delete_note(note_id):
                raise HttpError(404, "note %d not found" % note_id)
            log.info("deleted note id=%s", note_id)
            return 204, None, []
        raise HttpError(404, "not found")

    @staticmethod
    def _allow(method: str, *allowed: str) -> None:
        if method not in allowed:
            raise HttpError(405, "method not allowed", [("Allow", ", ".join(allowed))])

    def _maybe_fail(self) -> None:
        if self.settings.fault_mode == "errors":
            raise HttpError(500, "simulated failure (FAULT_MODE=errors)")

    # ---- Handlers ---------------------------------------------------------
    def readyz(self) -> Response:
        if self.settings.fault_mode == "readiness":
            return 503, {"status": "not ready", "reason": "simulated failure (FAULT_MODE=readiness)"}, []
        remaining = self.settings.startup_delay_seconds - (self.clock() - self.started_at)
        if remaining > 0:
            return 503, {"status": "not ready", "reason": "warming up, %.0f s left" % remaining}, []
        try:
            self.store.ping()
        except StoreError as err:
            log.warning("readiness check failed: %s", err)
            return 503, {"status": "not ready", "store": self.store.kind, "reason": str(err)}, []
        return 200, {"status": "ready", "store": self.store.kind}, []

    def render_metrics(self) -> str:
        try:
            notes = len(self.store.list_notes())
            store_up = True
        except StoreError:
            notes, store_up = None, False
        return self.metrics.render(self.settings.app_version, store_up, notes)

    def version(self) -> dict:
        return {
            "app": "notes-api",
            "version": self.settings.app_version,
            "env": self.settings.app_env,
            "hostname": self.hostname,
            "store": self.store.kind,
        }

    def _note_text(self, environ: dict) -> str:
        content_type = environ.get("CONTENT_TYPE", "")
        if not content_type.startswith("application/json"):
            raise HttpError(415, "Content-Type must be application/json")
        try:
            length = int(environ.get("CONTENT_LENGTH") or 0)
        except ValueError:
            raise HttpError(400, "invalid Content-Length") from None
        if length > MAX_BODY_BYTES:
            raise HttpError(413, "request body larger than %d bytes" % MAX_BODY_BYTES)
        raw = environ["wsgi.input"].read(length) if length > 0 else b""
        try:
            data = json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, ValueError):
            raise HttpError(400, "request body must be valid JSON") from None
        if not isinstance(data, dict) or not isinstance(data.get("text"), str):
            raise HttpError(400, 'expected a JSON object like {"text": "..."}')
        text = data["text"].strip()
        if not text:
            raise HttpError(400, "text must not be empty")
        if len(text) > self.settings.max_note_length:
            raise HttpError(400, "text longer than %d characters" % self.settings.max_note_length)
        return text


def _handler(path: str) -> str:
    """A small, fixed set of label values: never put raw paths in metrics."""
    if path in ("/api/notes", "/api/notes/"):
        return "notes"
    if _NOTE_PATH.match(path):
        return "note"
    return {"/healthz": "healthz", "/readyz": "readyz", "/api/version": "version",
            "/metrics": "metrics"}.get(path, "other")


def create_app(env=None) -> NotesApp:
    """Read settings, configure logging and build the application."""
    settings = load_settings(env)
    configure_logging(settings.log_level)
    if settings.fault_mode == "crash":
        log.error("FAULT_MODE=crash: exiting on purpose to simulate a broken release")
        # Exit code 3 tells gunicorn that the worker failed to boot, so the
        # whole server stops and the container exits (CrashLoopBackOff).
        raise SystemExit(3)
    metrics_dir = (os.environ if env is None else env).get("METRICS_DIR", DEFAULT_DIR)
    app = NotesApp(settings, metrics=Metrics(metrics_dir))
    log.info(
        "notes-api %s (env=%s) starting on %s; storage: %s",
        settings.app_version, settings.app_env, app.hostname, app.store.describe(),
    )
    if app.store.kind == "memory":
        log.warning(
            "DATABASE_URL and POSTGRESQL_HOST are not set: using the in-memory store; "
            "notes are lost on restart and not shared between replicas"
        )
    if settings.fault_mode != "none":
        log.warning("FAULT_MODE=%s is active", settings.fault_mode)
    return app
