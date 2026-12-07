#!/usr/bin/env python3
"""hello-web: a tiny HTTP app for the M03/M04 labs (Python standard library only)."""
import os
import signal
import socket
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

PORT = int(os.environ.get("PORT", "8080"))
GREETING = os.environ.get("GREETING", "Merhaba")
APP_VERSION = os.environ.get("APP_VERSION", "dev")
DATA_DIR = Path(os.environ.get("DATA_DIR", "/app/data"))


def next_visit():
    """Increase the visit counter stored in DATA_DIR and return it."""
    counter = DATA_DIR / "visits.txt"
    count = int(counter.read_text()) + 1 if counter.exists() else 1
    counter.write_text(str(count))
    return count


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/healthz":
            self.reply(200, "ok\n")
        elif self.path == "/":
            try:
                visits = next_visit()
            except OSError as err:
                # Typical cause: the process user cannot write to DATA_DIR.
                self.log_message("cannot write visit counter: %s", err)
                self.reply(500, f"error: cannot write to {DATA_DIR}: {err.strerror}\n")
                return
            self.reply(200, (
                f"{GREETING}\n"
                f"version: {APP_VERSION}\n"
                f"host: {socket.gethostname()}\n"
                f"uid: {os.getuid()} gid: {os.getgid()}\n"
                f"visits: {visits}\n"
            ))
        else:
            self.reply(404, "not found\n")

    def reply(self, status, body):
        data = body.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def stop(signum, frame):
    # A process running as PID 1 ignores SIGTERM unless it installs a handler.
    print("received SIGTERM, shutting down", flush=True)
    sys.exit(0)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, stop)
    print(f"hello-web {APP_VERSION} listening on 0.0.0.0:{PORT}", flush=True)
    HTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
