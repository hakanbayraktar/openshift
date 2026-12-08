"""Configuration for notes-api, read from environment variables only.

Non-secret values come from a ConfigMap (envFrom); the database user and
password come from a Secret (valueFrom.secretKeyRef). Nothing is read from
files and no default password exists.
"""
import logging
import os
import re
from dataclasses import dataclass, field
from typing import Dict, Mapping, Optional

from . import DEFAULT_APP_VERSION

FAULT_MODES = ("none", "readiness", "errors", "crash")
LOG_LEVELS = ("DEBUG", "INFO", "WARNING", "ERROR")

log = logging.getLogger("notes_api.config")

# Kubernetes injects "<SERVICE>_PORT=tcp://<ip>:<port>" for every Service in
# the namespace (service links). A Service named "postgresql" therefore
# overwrites POSTGRESQL_PORT with a URL instead of a number.
_SERVICE_LINK_PORT = re.compile(r"^tcp://[^:]+:(\d+)$")


class ConfigError(ValueError):
    """Raised when an environment variable has an invalid value."""


@dataclass(frozen=True)
class DatabaseSettings:
    """How to reach PostgreSQL. Either url or host must be set."""

    url: Optional[str] = None
    host: Optional[str] = None
    port: int = 5432
    user: Optional[str] = None
    password: Optional[str] = field(default=None, repr=False)
    dbname: Optional[str] = None
    connect_timeout: int = 3

    def connect_kwargs(self) -> Dict[str, object]:
        """Keyword arguments for psycopg.connect()."""
        if self.url:
            return {"conninfo": self.url, "connect_timeout": self.connect_timeout}
        kwargs: Dict[str, object] = {
            "host": self.host,
            "port": self.port,
            "connect_timeout": self.connect_timeout,
        }
        for key, value in (("user", self.user), ("password", self.password), ("dbname", self.dbname)):
            if value:
                kwargs[key] = value
        return kwargs

    def describe(self) -> str:
        """A log-safe description without the password."""
        if self.url:
            return "DATABASE_URL=" + redact_url(self.url)
        return "host=%s port=%s dbname=%s user=%s" % (self.host, self.port, self.dbname, self.user)


@dataclass(frozen=True)
class Settings:
    app_version: str = DEFAULT_APP_VERSION
    app_env: str = "local"
    log_level: str = "INFO"
    max_note_length: int = 500
    cors_allow_origin: Optional[str] = None
    fault_mode: str = "none"
    startup_delay_seconds: int = 0
    database: Optional[DatabaseSettings] = None


def redact_url(url: str) -> str:
    """Replace the password in postgresql://user:password@host/db with ***."""
    return re.sub(r"(://[^:/@]+:)[^@]*@", r"\1***@", url)


def _int(env: Mapping[str, str], name: str, default: int, minimum: int, maximum: int) -> int:
    raw = env.get(name, "").strip()
    if not raw:
        return default
    try:
        value = int(raw)
    except ValueError:
        raise ConfigError("%s must be an integer, got %r" % (name, raw)) from None
    if not minimum <= value <= maximum:
        raise ConfigError("%s must be between %d and %d, got %d" % (name, minimum, maximum, value))
    return value


def _port(env: Mapping[str, str]) -> int:
    raw = env.get("POSTGRESQL_PORT", "").strip()
    match = _SERVICE_LINK_PORT.match(raw)
    if match:
        log.warning(
            "POSTGRESQL_PORT looks like a Kubernetes service link (%s); using port %s. "
            "Set enableServiceLinks: false or rename the Service to avoid this.",
            raw, match.group(1),
        )
        return int(match.group(1))
    return _int(env, "POSTGRESQL_PORT", 5432, 1, 65535)


def load_database(env: Mapping[str, str]) -> Optional[DatabaseSettings]:
    """Return database settings, or None when no database is configured."""
    url = env.get("DATABASE_URL", "").strip()
    host = env.get("POSTGRESQL_HOST", "").strip()
    timeout = _int(env, "DB_CONNECT_TIMEOUT", 3, 1, 60)
    if url:
        if not url.startswith(("postgresql://", "postgres://")):
            raise ConfigError("DATABASE_URL must start with postgresql:// or postgres://")
        return DatabaseSettings(url=url, connect_timeout=timeout)
    if host:
        return DatabaseSettings(
            host=host,
            port=_port(env),
            user=env.get("POSTGRESQL_USER", "").strip() or None,
            password=env.get("POSTGRESQL_PASSWORD") or None,
            dbname=env.get("POSTGRESQL_DATABASE", "").strip() or None,
            connect_timeout=timeout,
        )
    return None


def load_settings(env: Optional[Mapping[str, str]] = None) -> Settings:
    """Build Settings from the environment (os.environ by default)."""
    env = os.environ if env is None else env

    version = env.get("APP_VERSION", "").strip() or DEFAULT_APP_VERSION
    app_env = env.get("APP_ENV", "").strip() or "local"

    log_level = env.get("LOG_LEVEL", "INFO").strip().upper() or "INFO"
    if log_level not in LOG_LEVELS:
        raise ConfigError("LOG_LEVEL must be one of %s, got %r" % (", ".join(LOG_LEVELS), log_level))

    fault_mode = env.get("FAULT_MODE", "none").strip().lower() or "none"
    if fault_mode not in FAULT_MODES:
        raise ConfigError("FAULT_MODE must be one of %s, got %r" % (", ".join(FAULT_MODES), fault_mode))

    return Settings(
        app_version=version[:64],
        app_env=app_env[:32],
        log_level=log_level,
        max_note_length=_int(env, "MAX_NOTE_LENGTH", 500, 1, 10000),
        cors_allow_origin=env.get("CORS_ALLOW_ORIGIN", "").strip() or None,
        fault_mode=fault_mode,
        startup_delay_seconds=_int(env, "STARTUP_DELAY_SECONDS", 0, 0, 600),
        database=load_database(env),
    )
