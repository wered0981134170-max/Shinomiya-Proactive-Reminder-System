"""SQLite 資料層。介面和提醒邏輯都透過這裡讀寫，不直接碰 SQL。"""
from __future__ import annotations

import sqlite3
from datetime import datetime
from pathlib import Path

FMT = "%Y-%m-%dT%H:%M:%S"

SCHEMA = """
CREATE TABLE IF NOT EXISTS items (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    kind        TEXT NOT NULL CHECK (kind IN ('memo', 'cal')),
    title       TEXT NOT NULL,
    due         TEXT,              -- 備忘錄：期限；行事曆：日程時間
    cal_level   TEXT,              -- 行事曆：plain / special
    pinned      TEXT,              -- 備忘錄：手動釘選的等級，NULL = 自動
    has_check   INTEGER NOT NULL DEFAULT 1,
    done_at     TEXT,
    deleted     INTEGER NOT NULL DEFAULT 0,
    created_at  TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS notified (
    item_id  INTEGER NOT NULL,
    key      TEXT NOT NULL,
    sent_at  TEXT NOT NULL,
    PRIMARY KEY (item_id, key)
);
CREATE TABLE IF NOT EXISTS settings (
    key   TEXT PRIMARY KEY,
    value TEXT
);
"""


def to_text(dt: datetime | None) -> str | None:
    return dt.strftime(FMT) if dt else None


def to_dt(text: str | None) -> datetime | None:
    return datetime.strptime(text, FMT) if text else None


class Database:
    def __init__(self, path: str | Path):
        self.path = str(path)
        self.conn = sqlite3.connect(self.path, timeout=5)
        self.conn.row_factory = sqlite3.Row
        self.conn.execute("PRAGMA journal_mode=WAL")   # 讓排程腳本和介面可以同時讀寫
        self.conn.executescript(SCHEMA)
        self.conn.commit()

    # ---------- items ----------
    def add_item(self, kind: str, title: str, due: datetime | None = None, *,
                 cal_level: str | None = None, pinned: str | None = None,
                 has_check: bool = True, created_at: datetime | None = None) -> int:
        cur = self.conn.execute(
            "INSERT INTO items (kind, title, due, cal_level, pinned, has_check, created_at) "
            "VALUES (?, ?, ?, ?, ?, ?, ?)",
            (kind, title, to_text(due), cal_level, pinned, int(has_check),
             to_text(created_at or datetime.now().replace(microsecond=0))),
        )
        self.conn.commit()
        return int(cur.lastrowid)

    def get(self, item_id: int) -> dict | None:
        row = self.conn.execute("SELECT * FROM items WHERE id = ?", (item_id,)).fetchone()
        return self._row(row) if row else None

    def items(self, *, kind: str | None = None, done: bool | None = None) -> list[dict]:
        sql, args = "SELECT * FROM items WHERE deleted = 0", []
        if kind:
            sql += " AND kind = ?"
            args.append(kind)
        if done is True:
            sql += " AND done_at IS NOT NULL"
        elif done is False:
            sql += " AND done_at IS NULL"
        return [self._row(r) for r in self.conn.execute(sql, args)]

    def set_done(self, item_id: int, when: datetime | None) -> None:
        self.conn.execute("UPDATE items SET done_at = ? WHERE id = ?", (to_text(when), item_id))
        self.conn.commit()

    def set_deleted(self, item_id: int, deleted: bool) -> None:
        self.conn.execute("UPDATE items SET deleted = ? WHERE id = ?", (int(deleted), item_id))
        self.conn.commit()

    def count(self) -> int:
        return self.conn.execute("SELECT COUNT(*) FROM items").fetchone()[0]

    @staticmethod
    def _row(row: sqlite3.Row) -> dict:
        d = dict(row)
        for k in ("due", "done_at", "created_at"):
            d[k] = to_dt(d[k])
        d["has_check"] = bool(d["has_check"])
        return d

    # ---------- notified ----------
    def was_notified(self, item_id: int, key: str) -> bool:
        return self.conn.execute(
            "SELECT 1 FROM notified WHERE item_id = ? AND key = ?", (item_id, key)
        ).fetchone() is not None

    def mark_notified(self, item_id: int, key: str, when: datetime) -> None:
        self.conn.execute(
            "INSERT OR IGNORE INTO notified (item_id, key, sent_at) VALUES (?, ?, ?)",
            (item_id, key, to_text(when)),
        )
        self.conn.commit()

    # ---------- settings ----------
    def setting(self, key: str, default: str | None = None) -> str | None:
        row = self.conn.execute("SELECT value FROM settings WHERE key = ?", (key,)).fetchone()
        return row[0] if row else default

    def set_setting(self, key: str, value: str | None) -> None:
        self.conn.execute(
            "INSERT INTO settings (key, value) VALUES (?, ?) "
            "ON CONFLICT(key) DO UPDATE SET value = excluded.value",
            (key, value),
        )
        self.conn.commit()
