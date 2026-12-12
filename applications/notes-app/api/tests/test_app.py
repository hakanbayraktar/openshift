"""Unit tests for the notes-api WSGI application (standard library only).

Run from applications/notes-app/api:
    python3 -m unittest discover -s tests -v
"""
import io
import json
import os
import sys
import tempfile
import unittest
from wsgiref.util import setup_testing_defaults

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from notes_api import DEFAULT_APP_VERSION  # noqa: E402
from notes_api.app import NotesApp, create_app  # noqa: E402
from notes_api.config import load_settings  # noqa: E402
from notes_api.metrics import Metrics  # noqa: E402
from notes_api.store import MemoryStore, StoreError  # noqa: E402


class FailingStore(MemoryStore):
    kind = "postgresql"

    def ping(self):
        raise StoreError("cannot connect to PostgreSQL: connection refused")

    def list_notes(self):
        raise StoreError("cannot connect to PostgreSQL: connection refused")


class FakeClock:
    def __init__(self):
        self.now = 1000.0

    def __call__(self):
        return self.now


def call(app, method, path, body=None, content_type="application/json", raw=None):
    environ = {}
    setup_testing_defaults(environ)
    data = raw if raw is not None else (json.dumps(body).encode() if body is not None else b"")
    environ.update({
        "REQUEST_METHOD": method,
        "PATH_INFO": path,
        "CONTENT_TYPE": content_type,
        "CONTENT_LENGTH": str(len(data)),
        "wsgi.input": io.BytesIO(data),
    })
    captured = {}

    def start_response(status, headers):
        captured["status"] = int(status.split()[0])
        captured["headers"] = dict(headers)

    payload = b"".join(app(environ, start_response))
    if captured["headers"].get("Content-Type", "").startswith("text/plain"):
        return captured["status"], payload.decode("utf-8"), captured["headers"]
    parsed = json.loads(payload) if payload else None
    return captured["status"], parsed, captured["headers"]


def make_app(env=None, store=None, clock=None):
    settings = load_settings(env or {})
    kwargs = {"store": store if store is not None else MemoryStore()}
    if clock is not None:
        kwargs["clock"] = clock
    return NotesApp(settings, **kwargs)


class HealthTests(unittest.TestCase):
    def test_healthz_ok(self):
        status, body, _ = call(make_app(), "GET", "/healthz")
        self.assertEqual(status, 200)
        self.assertEqual(body, {"status": "ok"})

    def test_healthz_does_not_touch_storage(self):
        status, _, _ = call(make_app(store=FailingStore()), "GET", "/healthz")
        self.assertEqual(status, 200)

    def test_readyz_memory(self):
        status, body, _ = call(make_app(), "GET", "/readyz")
        self.assertEqual(status, 200)
        self.assertEqual(body["store"], "memory")

    def test_readyz_fails_when_database_unreachable(self):
        status, body, _ = call(make_app(store=FailingStore()), "GET", "/readyz")
        self.assertEqual(status, 503)
        self.assertIn("connection refused", body["reason"])

    def test_readyz_fault_mode(self):
        status, _, _ = call(make_app({"FAULT_MODE": "readiness"}), "GET", "/readyz")
        self.assertEqual(status, 503)

    def test_readyz_startup_delay(self):
        clock = FakeClock()
        app = make_app({"STARTUP_DELAY_SECONDS": "10"}, clock=clock)
        self.assertEqual(call(app, "GET", "/readyz")[0], 503)
        clock.now += 11
        self.assertEqual(call(app, "GET", "/readyz")[0], 200)

    def test_healthz_rejects_post(self):
        status, _, headers = call(make_app(), "POST", "/healthz", body={})
        self.assertEqual(status, 405)
        self.assertEqual(headers["Allow"], "GET")


class VersionTests(unittest.TestCase):
    def test_default_version(self):
        status, body, _ = call(make_app(), "GET", "/api/version")
        self.assertEqual(status, 200)
        self.assertEqual(body["version"], DEFAULT_APP_VERSION)
        self.assertEqual(body["store"], "memory")
        self.assertTrue(body["hostname"])

    def test_version_from_env(self):
        _, body, _ = call(make_app({"APP_VERSION": "v2", "APP_ENV": "test"}), "GET", "/api/version")
        self.assertEqual(body["version"], "v2")
        self.assertEqual(body["env"], "test")


class NotesTests(unittest.TestCase):
    def setUp(self):
        self.app = make_app()

    def test_crud_flow(self):
        self.assertEqual(call(self.app, "GET", "/api/notes")[1], [])

        status, note, headers = call(self.app, "POST", "/api/notes", {"text": "  ilk not  "})
        self.assertEqual(status, 201)
        self.assertEqual(note["text"], "ilk not")
        self.assertEqual(headers["Location"], "/api/notes/%d" % note["id"])
        self.assertTrue(note["created_at"].endswith("Z"))

        status, notes, _ = call(self.app, "GET", "/api/notes")
        self.assertEqual(status, 200)
        self.assertEqual([n["text"] for n in notes], ["ilk not"])

        status, got, _ = call(self.app, "GET", "/api/notes/%d" % note["id"])
        self.assertEqual((status, got["id"]), (200, note["id"]))

        status, body, _ = call(self.app, "DELETE", "/api/notes/%d" % note["id"])
        self.assertEqual((status, body), (204, None))
        self.assertEqual(call(self.app, "DELETE", "/api/notes/%d" % note["id"])[0], 404)
        self.assertEqual(call(self.app, "GET", "/api/notes/%d" % note["id"])[0], 404)

    def test_utf8_text_round_trip(self):
        _, note, _ = call(self.app, "POST", "/api/notes", {"text": "çğıİöşü"})
        self.assertEqual(note["text"], "çğıİöşü")

    def test_rejects_empty_text(self):
        self.assertEqual(call(self.app, "POST", "/api/notes", {"text": "   "})[0], 400)

    def test_rejects_missing_text(self):
        self.assertEqual(call(self.app, "POST", "/api/notes", {"title": "x"})[0], 400)

    def test_rejects_non_object(self):
        self.assertEqual(call(self.app, "POST", "/api/notes", ["x"])[0], 400)

    def test_rejects_invalid_json(self):
        self.assertEqual(call(self.app, "POST", "/api/notes", raw=b"{not json")[0], 400)

    def test_rejects_wrong_content_type(self):
        status, _, _ = call(self.app, "POST", "/api/notes", raw=b"text=x", content_type="text/plain")
        self.assertEqual(status, 415)

    def test_rejects_too_long_text(self):
        app = make_app({"MAX_NOTE_LENGTH": "5"})
        self.assertEqual(call(app, "POST", "/api/notes", {"text": "123456"})[0], 400)

    def test_rejects_large_body(self):
        status, _, _ = call(self.app, "POST", "/api/notes", raw=b"x" * (17 * 1024))
        self.assertEqual(status, 413)

    def test_unknown_path(self):
        self.assertEqual(call(self.app, "GET", "/nope")[0], 404)

    def test_method_not_allowed(self):
        status, _, headers = call(self.app, "PUT", "/api/notes", {"text": "x"})
        self.assertEqual(status, 405)
        self.assertEqual(headers["Allow"], "GET, POST")

    def test_storage_error_returns_503(self):
        status, body, _ = call(make_app(store=FailingStore()), "GET", "/api/notes")
        self.assertEqual(status, 503)
        self.assertEqual(body["error"], "storage unavailable")

    def test_fault_mode_errors(self):
        app = make_app({"FAULT_MODE": "errors"})
        self.assertEqual(call(app, "GET", "/api/notes")[0], 500)
        self.assertEqual(call(app, "GET", "/healthz")[0], 200)


class CorsTests(unittest.TestCase):
    def test_no_cors_by_default(self):
        _, _, headers = call(make_app(), "GET", "/api/version")
        self.assertNotIn("Access-Control-Allow-Origin", headers)

    def test_cors_headers_and_preflight(self):
        app = make_app({"CORS_ALLOW_ORIGIN": "https://notes.example.com"})
        _, _, headers = call(app, "GET", "/api/version")
        self.assertEqual(headers["Access-Control-Allow-Origin"], "https://notes.example.com")
        status, body, _ = call(app, "OPTIONS", "/api/notes")
        self.assertEqual((status, body), (204, None))


class MetricsTests(unittest.TestCase):
    def test_metrics_count_requests(self):
        app = make_app()
        call(app, "GET", "/api/notes")
        call(app, "POST", "/api/notes", {"text": "hello"})
        call(app, "GET", "/api/notes/999")
        status, text, headers = call(app, "GET", "/metrics")
        self.assertEqual(status, 200)
        self.assertTrue(headers["Content-Type"].startswith("text/plain; version=0.0.4"))
        self.assertIn('notes_api_http_requests_total{handler="notes",method="GET",code="200"} 1', text)
        self.assertIn('notes_api_http_requests_total{handler="notes",method="POST",code="201"} 1', text)
        self.assertIn('notes_api_http_requests_total{handler="note",method="GET",code="404"} 1', text)
        self.assertIn('notes_api_http_request_duration_seconds_count{handler="notes"} 2', text)
        self.assertIn("notes_api_store_up 1", text)
        self.assertIn("notes_api_notes 1", text)
        self.assertIn('notes_api_info{version="%s"} 1' % DEFAULT_APP_VERSION, text)

    def test_metrics_store_down(self):
        app = make_app(store=FailingStore())
        _, text, _ = call(app, "GET", "/metrics")
        self.assertIn("notes_api_store_up 0", text)
        self.assertNotIn("notes_api_notes ", text)

    def test_metrics_errors_are_counted(self):
        app = make_app({"FAULT_MODE": "errors"})
        call(app, "GET", "/api/notes")
        _, text, _ = call(app, "GET", "/metrics")
        self.assertIn('notes_api_http_requests_total{handler="notes",method="GET",code="500"} 1', text)

    def test_histogram_buckets_are_cumulative(self):
        metrics = Metrics()
        metrics.observe("notes", "GET", 200, 0.003)
        metrics.observe("notes", "GET", 200, 0.2)
        text = metrics.render("v1", True, 0)
        self.assertIn('notes_api_http_request_duration_seconds_bucket{handler="notes",le="0.005"} 1', text)
        self.assertIn('notes_api_http_request_duration_seconds_bucket{handler="notes",le="0.25"} 2', text)
        self.assertIn('notes_api_http_request_duration_seconds_bucket{handler="notes",le="+Inf"} 2', text)

    def test_workers_are_added_up(self):
        with tempfile.TemporaryDirectory() as tmp:
            metrics = Metrics(tmp)
            metrics.observe("notes", "GET", 200, 0.01)
            # A second worker process wrote its own file.
            other = {"requests": {"notes|GET|200": 4}, "durations": {}}
            with open(os.path.join(tmp, "worker-1.json"), "w") as fh:
                json.dump(other, fh)
            text = metrics.render("v1", True, None)
        self.assertIn('notes_api_http_requests_total{handler="notes",method="GET",code="200"} 5', text)

    def test_unknown_paths_share_one_label(self):
        app = make_app()
        call(app, "GET", "/a")
        call(app, "GET", "/b")
        _, text, _ = call(app, "GET", "/metrics")
        self.assertIn('notes_api_http_requests_total{handler="other",method="GET",code="404"} 2', text)


class CreateAppTests(unittest.TestCase):
    def test_memory_store_without_database_env(self):
        with self.assertLogs("notes_api", level="WARNING") as logs:
            app = create_app({})
        self.assertEqual(app.store.kind, "memory")
        self.assertTrue(any("in-memory store" in line for line in logs.output))

    def test_postgres_store_selected_without_connecting(self):
        app = create_app({"POSTGRESQL_HOST": "notes-db", "POSTGRESQL_PASSWORD": "not-logged"})
        self.assertEqual(app.store.kind, "postgresql")
        self.assertNotIn("not-logged", app.store.describe())

    def test_crash_mode_exits(self):
        with self.assertRaises(SystemExit) as ctx:
            create_app({"FAULT_MODE": "crash"})
        self.assertEqual(ctx.exception.code, 3)


if __name__ == "__main__":
    unittest.main()
