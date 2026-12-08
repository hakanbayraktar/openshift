#!/usr/bin/env python3
"""notes-frontend: serves the static page and forwards /api/* to notes-api.

Standard library only. Configuration (environment variables):
  PORT                 listen port (default 8080)
  API_URL              where /api/* requests are forwarded, server side
                       (default http://notes-api:8080 - the Service name)
  PUBLIC_API_BASE_URL  optional; when set, the browser calls this URL directly
                       instead of the /api proxy (notes-api then needs
                       CORS_ALLOW_ORIGIN set to the frontend address)
  APP_VERSION          version shown in the page badge (default v1)
"""
import json
import os
import signal
import sys
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

# Version shown in the frontend badge when APP_VERSION is not set; change
# it to "v2" in your fork together with notes_api/__init__.py.
DEFAULT_APP_VERSION = "v1"
STATIC_DIR = Path(__file__).resolve().parent / "static"
# Only these files are served; there is no directory listing or path lookup.
STATIC_FILES = {
    "/": ("index.html", "text/html; charset=utf-8"),
    "/index.html": ("index.html", "text/html; charset=utf-8"),
    "/app.js": ("app.js", "text/javascript; charset=utf-8"),
    "/style.css": ("style.css", "text/css; charset=utf-8"),
}
PROXY_TIMEOUT = 5
MAX_BODY_BYTES = 16 * 1024
FORWARDED_RESPONSE_HEADERS = ("Content-Type", "Location", "Allow", "Cache-Control")


def load_config(env=None):
    env = os.environ if env is None else env
    api_url = (env.get("API_URL", "").strip() or "http://notes-api:8080").rstrip("/")
    if urllib.parse.urlsplit(api_url).scheme not in ("http", "https"):
        raise ValueError("API_URL must start with http:// or https://, got %r" % api_url)
    public = env.get("PUBLIC_API_BASE_URL", "").strip().rstrip("/")
    if public and urllib.parse.urlsplit(public).scheme not in ("http", "https"):
        raise ValueError("PUBLIC_API_BASE_URL must start with http:// or https://, got %r" % public)
    return {
        "port": int(env.get("PORT", "8080")),
        "api_url": api_url,
        "public_api_base_url": public,
        "app_version": (env.get("APP_VERSION", "").strip() or DEFAULT_APP_VERSION)[:64],
    }


def config_js(config):
    """JavaScript that exposes the browser-side settings as window.NOTES_CONFIG."""
    data = {"apiBaseUrl": config["public_api_base_url"], "frontendVersion": config["app_version"]}
    return "window.NOTES_CONFIG = %s;\n" % json.dumps(data)


def content_security_policy(config):
    connect = "'self'"
    if config["public_api_base_url"]:
        parts = urllib.parse.urlsplit(config["public_api_base_url"])
        connect += " %s://%s" % (parts.scheme, parts.netloc)
    return "default-src 'self'; connect-src %s; frame-ancestors 'none'" % connect


def make_handler(config):
    class Handler(BaseHTTPRequestHandler):
        server_version = "notes-frontend"
        protocol_version = "HTTP/1.1"

        def do_GET(self):  # noqa: N802 - name required by BaseHTTPRequestHandler
            path = urllib.parse.urlsplit(self.path).path
            if path == "/healthz":
                self._send(200, b'{"status": "ok"}\n', "application/json")
            elif path == "/config.js":
                self._send(200, config_js(config).encode("utf-8"), "text/javascript; charset=utf-8")
            elif path == "/api" or path.startswith("/api/"):
                self._proxy()
            elif path in STATIC_FILES:
                name, ctype = STATIC_FILES[path]
                self._send(200, (STATIC_DIR / name).read_bytes(), ctype)
            else:
                self._send(404, b"not found\n", "text/plain; charset=utf-8")

        def do_POST(self):  # noqa: N802
            self._proxy_or_405()

        def do_DELETE(self):  # noqa: N802
            self._proxy_or_405()

        def _proxy_or_405(self):
            path = urllib.parse.urlsplit(self.path).path
            if path == "/api" or path.startswith("/api/"):
                self._proxy()
            else:
                self._send(405, b"method not allowed\n", "text/plain; charset=utf-8", [("Allow", "GET")])

        def _proxy(self):
            length = int(self.headers.get("Content-Length") or 0)
            if length > MAX_BODY_BYTES:
                self._send(413, b'{"error": "request body too large"}\n', "application/json")
                return
            body = self.rfile.read(length) if length else None
            # The target host is fixed by API_URL; only the path and query
            # string of the incoming request are appended.
            parts = urllib.parse.urlsplit(self.path)
            url = config["api_url"] + parts.path + ("?" + parts.query if parts.query else "")
            request = urllib.request.Request(url, data=body, method=self.command)
            if self.headers.get("Content-Type"):
                request.add_header("Content-Type", self.headers["Content-Type"])
            try:
                with urllib.request.urlopen(request, timeout=PROXY_TIMEOUT) as resp:
                    self._relay(resp.status, resp.read(), resp.headers)
            except urllib.error.HTTPError as err:
                self._relay(err.code, err.read(), err.headers)
            except (urllib.error.URLError, OSError) as err:
                reason = getattr(err, "reason", err)
                self.log_message("cannot reach notes-api at %s: %s", config["api_url"], reason)
                payload = json.dumps({"error": "notes-api unreachable", "api_url": config["api_url"]})
                self._send(502, (payload + "\n").encode("utf-8"), "application/json")

        def _relay(self, status, payload, headers):
            extra = [(h, headers[h]) for h in FORWARDED_RESPONSE_HEADERS if h != "Content-Type" and headers.get(h)]
            self._send(status, payload, headers.get("Content-Type") or "application/octet-stream", extra)

        def _send(self, status, payload, ctype, extra=None):
            self.send_response(status)
            if status != 204:  # a 204 response carries no body and no length
                self.send_header("Content-Type", ctype)
                self.send_header("Content-Length", str(len(payload)))
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Content-Security-Policy", content_security_policy(config))
            if not any(name == "Cache-Control" for name, _ in (extra or [])):
                self.send_header("Cache-Control", "no-store")
            for name, value in extra or []:
                self.send_header(name, value)
            self.end_headers()
            if self.command != "HEAD" and status not in (204, 304):
                self.wfile.write(payload)

        def log_message(self, format, *args):  # noqa: A002 - signature from the base class
            sys.stdout.write("%s - %s\n" % (self.address_string(), format % args))
            sys.stdout.flush()

    return Handler


def _stop(signum, frame):
    # A process running as PID 1 ignores SIGTERM unless it installs a handler.
    print("received signal %d, shutting down" % signum, flush=True)
    sys.exit(0)


def main():
    config = load_config()
    signal.signal(signal.SIGTERM, _stop)
    print("notes-frontend %s listening on 0.0.0.0:%d, forwarding /api/* to %s"
          % (config["app_version"], config["port"], config["api_url"]), flush=True)
    if config["public_api_base_url"]:
        print("browser calls the API directly at %s (CORS must allow this frontend)"
              % config["public_api_base_url"], flush=True)
    server = ThreadingHTTPServer(("0.0.0.0", config["port"]), make_handler(config))
    server.daemon_threads = True
    server.serve_forever()


if __name__ == "__main__":
    main()
