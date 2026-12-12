"""Prometheus metrics for notes-api (text exposition format, standard library only).

gunicorn runs several worker processes and each one has its own memory.
A scrape reaches only one of them, so per-process counters would jump up
and down between scrapes. Every worker therefore writes its counters to its
own file in a shared directory (default /dev/shm/notes-api-metrics), and
GET /metrics adds up the files of all workers.
"""
import glob
import json
import logging
import os
import threading
from typing import Dict, List, Optional, Tuple

log = logging.getLogger("notes_api")

# Upper bounds of the request duration histogram, in seconds.
BUCKETS = (0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5)
DEFAULT_DIR = "/dev/shm/notes-api-metrics"

Requests = Dict[str, int]          # "handler|method|code" -> count
Durations = Dict[str, List[float]]  # handler -> bucket counts, total count, sum


class Metrics:
    """Request counters and a duration histogram, shared between workers."""

    def __init__(self, directory: Optional[str] = None):
        self.lock = threading.Lock()
        self.requests: Requests = {}
        self.durations: Durations = {}
        self.directory = None
        if directory:
            try:
                os.makedirs(directory, exist_ok=True)
                self.directory = directory
            except OSError as err:
                log.warning("metrics directory %s not usable (%s): counting per process", directory, err)

    def observe(self, handler: str, method: str, code: int, seconds: float) -> None:
        with self.lock:
            key = "%s|%s|%d" % (handler, method, code)
            self.requests[key] = self.requests.get(key, 0) + 1
            hist = self.durations.setdefault(handler, [0] * (len(BUCKETS) + 1) + [0.0])
            for i, bound in enumerate(BUCKETS):
                if seconds <= bound:
                    hist[i] += 1
            hist[len(BUCKETS)] += 1
            hist[-1] += seconds
            if self.directory:
                self._save()

    def _save(self) -> None:
        path = os.path.join(self.directory, "worker-%d.json" % os.getpid())
        tmp = path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as fh:
            json.dump({"requests": self.requests, "durations": self.durations}, fh)
        os.replace(tmp, path)  # readers never see a half-written file

    def totals(self) -> Tuple[Requests, Durations]:
        """Counters of all workers (or of this process without a directory)."""
        if not self.directory:
            with self.lock:
                return dict(self.requests), {k: list(v) for k, v in self.durations.items()}
        requests: Requests = {}
        durations: Durations = {}
        for path in glob.glob(os.path.join(self.directory, "worker-*.json")):
            try:
                with open(path, encoding="utf-8") as fh:
                    data = json.load(fh)
            except (OSError, ValueError):
                continue
            for key, value in data.get("requests", {}).items():
                requests[key] = requests.get(key, 0) + value
            for handler, values in data.get("durations", {}).items():
                acc = durations.setdefault(handler, [0] * (len(BUCKETS) + 1) + [0.0])
                for i, value in enumerate(values):
                    acc[i] += value
        return requests, durations

    def render(self, version: str, store_up: bool, notes: Optional[int]) -> str:
        requests, durations = self.totals()
        out = [
            "# HELP notes_api_info Version of the running notes-api.",
            "# TYPE notes_api_info gauge",
            'notes_api_info{version="%s"} 1' % _escape(version),
            "# HELP notes_api_http_requests_total HTTP requests by handler, method and status code.",
            "# TYPE notes_api_http_requests_total counter",
        ]
        for key in sorted(requests):
            handler, method, code = key.split("|")
            out.append('notes_api_http_requests_total{handler="%s",method="%s",code="%s"} %d'
                       % (handler, method, code, requests[key]))
        out += [
            "# HELP notes_api_http_request_duration_seconds Time spent answering HTTP requests.",
            "# TYPE notes_api_http_request_duration_seconds histogram",
        ]
        for handler in sorted(durations):
            hist = durations[handler]
            for i, bound in enumerate(BUCKETS):
                out.append('notes_api_http_request_duration_seconds_bucket{handler="%s",le="%s"} %d'
                           % (handler, bound, hist[i]))
            count = hist[len(BUCKETS)]
            out.append('notes_api_http_request_duration_seconds_bucket{handler="%s",le="+Inf"} %d'
                       % (handler, count))
            out.append('notes_api_http_request_duration_seconds_sum{handler="%s"} %.6f' % (handler, hist[-1]))
            out.append('notes_api_http_request_duration_seconds_count{handler="%s"} %d' % (handler, count))
        out += [
            "# HELP notes_api_store_up 1 if the note storage answered the last scrape, else 0.",
            "# TYPE notes_api_store_up gauge",
            "notes_api_store_up %d" % (1 if store_up else 0),
        ]
        if notes is not None:
            out += [
                "# HELP notes_api_notes Number of stored notes.",
                "# TYPE notes_api_notes gauge",
                "notes_api_notes %d" % notes,
            ]
        return "\n".join(out) + "\n"


def _escape(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
