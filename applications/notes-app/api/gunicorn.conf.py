"""gunicorn settings for notes-api.

The S2I Python builder runs plain "gunicorn" when this file exists and
contains wsgi_app, so the same settings apply to S2I and Containerfile builds.
"""
import os

wsgi_app = "wsgi:application"

# OpenShift containers must not use ports below 1024; 8080 is the convention.
bind = "0.0.0.0:%s" % os.environ.get("PORT", "8080")
# Every worker is a separate process with its own memory. Without a database
# the in-memory store would differ per worker, so use a single worker then.
_has_database = bool(os.environ.get("DATABASE_URL") or os.environ.get("POSTGRESQL_HOST"))
workers = int(os.environ.get("WEB_CONCURRENCY", "2" if _has_database else "1"))
threads = int(os.environ.get("GUNICORN_THREADS", "4"))
timeout = 30
graceful_timeout = 20

# Logs go to stdout/stderr so that "oc logs" shows them.
accesslog = "-"
errorlog = "-"
loglevel = os.environ.get("LOG_LEVEL", "info").lower()

# Heartbeat files in memory instead of the container's writable layer.
worker_tmp_dir = "/dev/shm"
