"""Tests for notes-frontend: configuration, static files and the /api proxy.

Run from applications/notes-app/frontend:
    python3 -m unittest discover -s tests -v
"""
import json
import os
import sys
import threading
import unittest
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

import app as frontend  # noqa: E402


class ConfigTests(unittest.TestCase):
    def test_defaults(self):
        cfg = frontend.load_config({})
        self.assertEqual(cfg["api_url"], "http://notes-api:8080")
        self.assertEqual(cfg["public_api_base_url"], "")
        self.assertEqual(cfg["app_version"], frontend.DEFAULT_APP_VERSION)

    def test_trailing_slash_removed(self):
        cfg = frontend.load_config({"API_URL": "http://api:8080/", "PUBLIC_API_BASE_URL": "https://x.example/"})
        self.assertEqual((cfg["api_url"], cfg["public_api_base_url"]), ("http://api:8080", "https://x.example"))

    def test_rejects_bad_scheme(self):
        with self.assertRaises(ValueError):
            frontend.load_config({"API_URL": "notes-api:8080"})

    def test_config_js_is_json(self):
        js = frontend.config_js(frontend.load_config({"APP_VERSION": 'v2"</script>'}))
        self.assertTrue(js.startswith("window.NOTES_CONFIG = "))
        data = json.loads(js[len("window.NOTES_CONFIG = "):].rstrip(";\n"))
        self.assertEqual(data["frontendVersion"], 'v2"</script>')

    def test_csp_allows_public_api_origin(self):
        csp = frontend.content_security_policy(
            frontend.load_config({"PUBLIC_API_BASE_URL": "https://api.example.com/base"}))
        self.assertIn("connect-src 'self' https://api.example.com;", csp)


class FakeApi(BaseHTTPRequestHandler):
    def do_GET(self):  # noqa: N802
        if self.path.startswith("/api/version"):
            self._json(200, {"version": "v2", "path": self.path})
        else:
            self._json(404, {"error": "not found"})

    def do_POST(self):  # noqa: N802
        body = self.rfile.read(int(self.headers["Content-Length"]))
        self._json(201, {"echo": json.loads(body), "ctype": self.headers["Content-Type"]})

    def do_DELETE(self):  # noqa: N802
        self.send_response(204)
        self.end_headers()

    def _json(self, status, data):
        payload = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def log_message(self, *args):
        pass


def serve(handler):
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


class ServerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.api = serve(FakeApi)
        cfg = frontend.load_config({"API_URL": "http://127.0.0.1:%d" % cls.api.server_port})
        handler = frontend.make_handler(cfg)
        handler.log_message = lambda *a: None
        cls.web = serve(handler)
        cls.base = "http://127.0.0.1:%d" % cls.web.server_port

    @classmethod
    def tearDownClass(cls):
        for server in (cls.web, cls.api):
            server.shutdown()
            server.server_close()

    def request(self, path, method="GET", body=None):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(self.base + path, data=data, method=method)
        if data is not None:
            req.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(req, timeout=5) as resp:
                return resp.status, resp.read(), resp.headers
        except urllib.error.HTTPError as err:
            return err.code, err.read(), err.headers

    def test_static_index(self):
        status, body, headers = self.request("/")
        self.assertEqual(status, 200)
        self.assertIn(b"notes-app", body)
        self.assertIn("default-src 'self'", headers["Content-Security-Policy"])

    def test_only_known_files(self):
        self.assertEqual(self.request("/../app.py")[0], 404)
        self.assertEqual(self.request("/static/app.js")[0], 404)

    def test_healthz(self):
        self.assertEqual(self.request("/healthz")[0], 200)

    def test_proxy_get_keeps_query(self):
        status, body, _ = self.request("/api/version?x=1")
        self.assertEqual(status, 200)
        self.assertEqual(json.loads(body), {"version": "v2", "path": "/api/version?x=1"})

    def test_proxy_post(self):
        status, body, _ = self.request("/api/notes", "POST", {"text": "a"})
        self.assertEqual(status, 201)
        self.assertEqual(json.loads(body)["echo"], {"text": "a"})

    def test_proxy_delete_204(self):
        status, body, _ = self.request("/api/notes/1", "DELETE")
        self.assertEqual((status, body), (204, b""))

    def test_proxy_passes_errors(self):
        self.assertEqual(self.request("/api/nope")[0], 404)

    def test_post_outside_api(self):
        self.assertEqual(self.request("/", "POST", {})[0], 405)


class UnreachableApiTests(unittest.TestCase):
    def test_502_when_api_down(self):
        cfg = frontend.load_config({"API_URL": "http://127.0.0.1:9"})
        handler = frontend.make_handler(cfg)
        handler.log_message = lambda *a: None
        web = serve(handler)
        try:
            url = "http://127.0.0.1:%d/api/notes" % web.server_port
            with self.assertRaises(urllib.error.HTTPError) as ctx:
                urllib.request.urlopen(url, timeout=10)
            self.assertEqual(ctx.exception.code, 502)
        finally:
            web.shutdown()
            web.server_close()


if __name__ == "__main__":
    unittest.main()
