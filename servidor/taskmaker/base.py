"""La base de datos: SQLite en un archivo."""

import sqlite3
import threading
from contextlib import contextmanager
from pathlib import Path

ESQUEMA = """
CREATE TABLE IF NOT EXISTS cuentas (
  id INTEGER PRIMARY KEY, correo TEXT NOT NULL UNIQUE, nombre TEXT NOT NULL, bio TEXT NOT NULL DEFAULT '', clave TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS sesiones (
  huella TEXT PRIMARY KEY, cuenta INTEGER NOT NULL REFERENCES cuentas(id) ON DELETE CASCADE, vence INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS fotos (
  id TEXT PRIMARY KEY, cuenta INTEGER NOT NULL REFERENCES cuentas(id) ON DELETE CASCADE,
  cual TEXT NOT NULL CHECK (cual IN ('foto', 'portada')), jpeg BLOB NOT NULL, UNIQUE (cuenta, cual));
CREATE TABLE IF NOT EXISTS tareas (
  cuenta INTEGER NOT NULL REFERENCES cuentas(id) ON DELETE CASCADE, id TEXT NOT NULL, titulo TEXT NOT NULL, nota TEXT NOT NULL,
  categoria TEXT NOT NULL, estado TEXT NOT NULL, inicio TEXT NOT NULL, fin TEXT NOT NULL, PRIMARY KEY (cuenta, id));
"""


class Base:
    def __init__(self, archivo: str) -> None:
        if archivo != ":memory:":
            Path(archivo).parent.mkdir(parents=True, exist_ok=True)
        self._turno = threading.RLock()
        self._con = sqlite3.connect(archivo, check_same_thread=False, isolation_level=None)
        self._con.row_factory = sqlite3.Row
        self._con.executescript("PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON;" + ESQUEMA)

    def todos(self, sql: str, *v) -> list[dict]:
        with self._turno:
            return [dict(f) for f in self._con.execute(sql, v)]

    def uno(self, sql: str, *v) -> dict | None:
        return next(iter(self.todos(sql, *v)), None)

    def hacer(self, sql: str, *v) -> int:
        """Devuelve cuántas filas cambiaron."""
        with self._turno:
            return self._con.execute(sql, v).rowcount

    @contextmanager
    def juntos(self):
        """Todo o nada."""
        with self._turno:
            self._con.execute("BEGIN IMMEDIATE")
            try:
                yield
                self._con.execute("COMMIT")
            except BaseException:
                self._con.execute("ROLLBACK")
                raise
