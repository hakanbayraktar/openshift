"""Storage back ends for notes: in-memory (default) and PostgreSQL."""
import itertools
import threading
from datetime import datetime, timezone
from typing import Callable, Dict, List, Optional

from .config import DatabaseSettings

Note = Dict[str, object]

# Arbitrary constant used as a PostgreSQL advisory lock key so that several
# gunicorn workers or replicas do not run CREATE TABLE at the same moment.
_SCHEMA_LOCK_KEY = 4207001

_SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS notes (
    id         BIGSERIAL PRIMARY KEY,
    text       TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
)
"""


class StoreError(RuntimeError):
    """The storage back end is not reachable or failed."""


def _iso(value: datetime) -> str:
    return value.astimezone(timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")


class MemoryStore:
    """Thread-safe in-memory store. Data is lost when the process exits."""

    kind = "memory"

    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._ids = itertools.count(1)
        self._notes: Dict[int, Note] = {}

    def describe(self) -> str:
        return "in-memory (data is lost on restart and not shared between replicas)"

    def ping(self) -> None:
        return None

    def list_notes(self) -> List[Note]:
        with self._lock:
            return [dict(n) for _, n in sorted(self._notes.items())]

    def get_note(self, note_id: int) -> Optional[Note]:
        with self._lock:
            note = self._notes.get(note_id)
            return dict(note) if note else None

    def add_note(self, text: str) -> Note:
        with self._lock:
            note_id = next(self._ids)
            note: Note = {"id": note_id, "text": text, "created_at": _iso(datetime.now(timezone.utc))}
            self._notes[note_id] = note
            return dict(note)

    def delete_note(self, note_id: int) -> bool:
        with self._lock:
            return self._notes.pop(note_id, None) is not None


class PostgresStore:
    """PostgreSQL store using psycopg 3.

    A new connection is opened for every operation. This is slower than a
    pool but keeps the code short and recovers on its own when the database
    Pod restarts, which is what the labs exercise.
    """

    kind = "postgresql"

    def __init__(self, settings: DatabaseSettings, connect: Optional[Callable[..., object]] = None) -> None:
        self._settings = settings
        self._connect = connect
        self._schema_ready = False
        self._schema_lock = threading.Lock()

    def describe(self) -> str:
        return "postgresql (%s)" % self._settings.describe()

    def _connection(self):
        if self._connect is None:
            # Imported lazily: the in-memory mode and the unit tests do not
            # need psycopg installed.
            import psycopg  # pylint: disable=import-outside-toplevel

            self._connect = psycopg.connect
        try:
            return self._connect(**self._settings.connect_kwargs())
        except Exception as err:  # psycopg.OperationalError and friends
            raise StoreError("cannot connect to PostgreSQL: %s" % _first_line(err)) from err

    def _run(self, sql: str, params: tuple = (), fetch: str = "none"):
        self._ensure_schema()
        conn = self._connection()
        try:
            with conn:  # commits on success, rolls back on error
                with conn.cursor() as cur:
                    cur.execute(sql, params)
                    if fetch == "one":
                        return cur.fetchone()
                    if fetch == "all":
                        return cur.fetchall()
                    return cur.rowcount
        except StoreError:
            raise
        except Exception as err:
            raise StoreError("PostgreSQL query failed: %s" % _first_line(err)) from err
        finally:
            conn.close()

    def _ensure_schema(self) -> None:
        if self._schema_ready:
            return
        with self._schema_lock:
            if self._schema_ready:
                return
            conn = self._connection()  # raises StoreError on its own
            try:
                with conn:
                    with conn.cursor() as cur:
                        cur.execute("SELECT pg_advisory_xact_lock(%s)", (_SCHEMA_LOCK_KEY,))
                        cur.execute(_SCHEMA_SQL)
            except Exception as err:
                raise StoreError("cannot create the notes table: %s" % _first_line(err)) from err
            finally:
                conn.close()
            self._schema_ready = True

    def ping(self) -> None:
        conn = self._connection()
        try:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
                cur.fetchone()
        except Exception as err:
            raise StoreError("PostgreSQL ping failed: %s" % _first_line(err)) from err
        finally:
            conn.close()

    @staticmethod
    def _row(row) -> Note:
        return {"id": int(row[0]), "text": row[1], "created_at": _iso(row[2])}

    def list_notes(self) -> List[Note]:
        rows = self._run("SELECT id, text, created_at FROM notes ORDER BY id", fetch="all")
        return [self._row(r) for r in rows]

    def get_note(self, note_id: int) -> Optional[Note]:
        row = self._run("SELECT id, text, created_at FROM notes WHERE id = %s", (note_id,), fetch="one")
        return self._row(row) if row else None

    def add_note(self, text: str) -> Note:
        row = self._run(
            "INSERT INTO notes (text) VALUES (%s) RETURNING id, text, created_at", (text,), fetch="one"
        )
        return self._row(row)

    def delete_note(self, note_id: int) -> bool:
        return self._run("DELETE FROM notes WHERE id = %s", (note_id,)) > 0


def _first_line(err: BaseException) -> str:
    text = str(err).strip() or err.__class__.__name__
    return text.splitlines()[0]


def make_store(database: Optional[DatabaseSettings]):
    """Pick the back end: PostgreSQL when configured, otherwise in-memory."""
    if database is None:
        return MemoryStore()
    return PostgresStore(database)
