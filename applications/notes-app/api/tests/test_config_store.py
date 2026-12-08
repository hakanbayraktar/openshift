"""Unit tests for configuration parsing and the PostgreSQL store (with a fake driver)."""
import os
import sys
import unittest
from datetime import datetime, timezone

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from notes_api.config import ConfigError, DatabaseSettings, load_settings, redact_url  # noqa: E402
from notes_api.store import MemoryStore, PostgresStore, StoreError, make_store  # noqa: E402


class ConfigTests(unittest.TestCase):
    def test_defaults(self):
        s = load_settings({})
        self.assertIsNone(s.database)
        self.assertEqual((s.log_level, s.fault_mode, s.startup_delay_seconds), ("INFO", "none", 0))

    def test_database_url(self):
        s = load_settings({"DATABASE_URL": "postgresql://notes:secret@db:5432/notes"})
        self.assertEqual(s.database.connect_kwargs()["conninfo"], "postgresql://notes:secret@db:5432/notes")
        self.assertNotIn("secret", s.database.describe())

    def test_database_url_wins_over_host(self):
        s = load_settings({"DATABASE_URL": "postgresql://db/notes", "POSTGRESQL_HOST": "other"})
        self.assertEqual(s.database.url, "postgresql://db/notes")

    def test_rejects_non_postgres_url(self):
        with self.assertRaises(ConfigError):
            load_settings({"DATABASE_URL": "mysql://db/notes"})

    def test_postgresql_variables(self):
        s = load_settings({
            "POSTGRESQL_HOST": "notes-db", "POSTGRESQL_PORT": "5433", "POSTGRESQL_USER": "notes",
            "POSTGRESQL_PASSWORD": "pw", "POSTGRESQL_DATABASE": "notes",
        })
        self.assertEqual(s.database.connect_kwargs(), {
            "host": "notes-db", "port": 5433, "connect_timeout": 3,
            "user": "notes", "password": "pw", "dbname": "notes",
        })
        self.assertNotIn("pw", repr(s.database))

    def test_service_link_port_is_tolerated(self):
        with self.assertLogs("notes_api.config", level="WARNING"):
            s = load_settings({"POSTGRESQL_HOST": "postgresql", "POSTGRESQL_PORT": "tcp://172.30.12.7:5432"})
        self.assertEqual(s.database.port, 5432)

    def test_invalid_values(self):
        for env in ({"POSTGRESQL_HOST": "db", "POSTGRESQL_PORT": "abc"}, {"FAULT_MODE": "boom"},
                    {"LOG_LEVEL": "LOUD"}, {"STARTUP_DELAY_SECONDS": "-1"}, {"MAX_NOTE_LENGTH": "0"}):
            with self.subTest(env=env), self.assertRaises(ConfigError):
                load_settings(env)

    def test_redact_url(self):
        self.assertEqual(redact_url("postgresql://u:p%40ss@h/db"), "postgresql://u:***@h/db")
        self.assertEqual(redact_url("postgresql://h/db"), "postgresql://h/db")

    def test_make_store(self):
        self.assertIsInstance(make_store(None), MemoryStore)
        self.assertIsInstance(make_store(DatabaseSettings(host="db")), PostgresStore)


class FakeCursor:
    def __init__(self, db):
        self.db = db
        self.rowcount = 0
        self._result = []

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def execute(self, sql, params=()):
        self.db.statements.append(" ".join(sql.split()))
        now = datetime(2026, 12, 8, 9, 0, tzinfo=timezone.utc)
        if sql.startswith("INSERT"):
            self.db.next_id += 1
            row = (self.db.next_id, params[0], now)
            self.db.rows[row[0]] = row
            self._result = [row]
        elif sql.startswith("SELECT id, text, created_at FROM notes WHERE"):
            row = self.db.rows.get(params[0])
            self._result = [row] if row else []
        elif sql.startswith("SELECT id, text, created_at FROM notes"):
            self._result = [self.db.rows[k] for k in sorted(self.db.rows)]
        elif sql.startswith("DELETE"):
            self.rowcount = 1 if self.db.rows.pop(params[0], None) else 0
        elif sql.startswith("SELECT 1"):
            self._result = [(1,)]

    def fetchone(self):
        return self._result[0] if self._result else None

    def fetchall(self):
        return list(self._result)


class FakeConnection:
    def __init__(self, db):
        self.db = db

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def cursor(self):
        return FakeCursor(self.db)

    def close(self):
        self.db.closed += 1


class FakeDb:
    def __init__(self):
        self.rows = {}
        self.next_id = 0
        self.statements = []
        self.closed = 0
        self.connect_calls = []

    def connect(self, **kwargs):
        self.connect_calls.append(kwargs)
        return FakeConnection(self)


class PostgresStoreTests(unittest.TestCase):
    def setUp(self):
        self.db = FakeDb()
        self.store = PostgresStore(DatabaseSettings(host="db", user="u", password="p", dbname="notes"),
                                   connect=self.db.connect)

    def test_crud_and_schema_once(self):
        note = self.store.add_note("merhaba")
        self.assertEqual(note, {"id": 1, "text": "merhaba", "created_at": "2026-12-08T09:00:00Z"})
        self.assertEqual([n["id"] for n in self.store.list_notes()], [1])
        self.assertEqual(self.store.get_note(1)["text"], "merhaba")
        self.assertTrue(self.store.delete_note(1))
        self.assertFalse(self.store.delete_note(1))
        self.assertIsNone(self.store.get_note(1))
        creates = [s for s in self.db.statements if s.startswith("CREATE TABLE")]
        self.assertEqual(len(creates), 1)
        self.assertIn("SELECT pg_advisory_xact_lock(%s)", self.db.statements)
        self.assertEqual(self.db.closed, len(self.db.connect_calls))
        self.assertEqual(self.db.connect_calls[0]["host"], "db")

    def test_ping(self):
        self.store.ping()
        self.assertIn("SELECT 1", self.db.statements)

    def test_connection_error_becomes_store_error(self):
        def refuse(**kwargs):
            raise OSError("connection refused\nmore detail")

        store = PostgresStore(DatabaseSettings(host="db"), connect=refuse)
        with self.assertRaises(StoreError) as ctx:
            store.list_notes()
        self.assertEqual(str(ctx.exception), "cannot connect to PostgreSQL: connection refused")
        with self.assertRaises(StoreError):
            store.ping()


if __name__ == "__main__":
    unittest.main()
