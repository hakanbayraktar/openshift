#!/usr/bin/env python3
"""Entry point for notes-api.

- In containers, gunicorn loads "wsgi:application" (see gunicorn.conf.py).
- For a quick local run without gunicorn: python3 wsgi.py
  (single-threaded standard library server, for development only).
"""
import os
import signal
import sys
from wsgiref.simple_server import WSGIRequestHandler, make_server

from notes_api.app import create_app

application = create_app()


class _QuietHandler(WSGIRequestHandler):
    def log_message(self, format, *args):  # noqa: A002 - signature from the base class
        sys.stdout.write("%s - %s\n" % (self.address_string(), format % args))
        sys.stdout.flush()


def _stop(signum, frame):
    print("received signal %d, shutting down" % signum, flush=True)
    sys.exit(0)


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8080"))
    signal.signal(signal.SIGTERM, _stop)
    print("development server on http://127.0.0.1:%d (use gunicorn in containers)" % port, flush=True)
    with make_server("0.0.0.0", port, application, handler_class=_QuietHandler) as server:
        server.serve_forever()
