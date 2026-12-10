"""提醒邏輯：純 Python、不依賴 Qt。

系統匣版每分鐘呼叫一次 tick()；若日後想改用 Windows 工作排程器，
只要讓排程執行 `main.py --remind-once`，呼叫的是同一套邏輯。

每一種提醒都會在 notified 表留下一筆（item_id + key），
所以重複呼叫不會重複通知，程式關掉一陣子再開也會補上錯過的提醒。
"""
from __future__ import annotations

from datetime import datetime, timedelta

from .db import Database
from .levels import (CAL_OFFSET_NAMES, CAL_OFFSETS, CAL_SPECIAL, LEVEL_NAMES, LIMIT,
                     LIMIT_REPEAT, LIMIT_WINDOW, OVERDUE, URGENT, human_left, level_since,
                     memo_level)
from .notifier import Notifier

BOOT_ID = 0   # 開機通知用的假 item_id


class ReminderEngine:
    def __init__(self, db: Database, notifier: Notifier):
        self.db = db
        self.notifier = notifier
        self.paused_until: datetime | None = None

    # ------------------------------------------------------------ 開機通知
    def boot_summary(self, now: datetime) -> str | None:
        """所有等級的備忘錄都有開機通知：合併成一則摘要，外加今天的日程。"""
        memos = self.db.items(kind="memo", done=False)
        counts = {OVERDUE: 0, LIMIT: 0, URGENT: 0, "normal": 0}
        ranked = []
        for m in memos:
            lv = memo_level(m["due"], now, m["pinned"])
            counts[lv] += 1
            ranked.append((["overdue", "limit", "urgent", "normal"].index(lv), m["due"] or datetime.max, m))
        today = [c for c in self.db.items(kind="cal", done=False)
                 if c["due"] and c["due"].date() == now.date()]
        if not memos and not today:
            return None

        parts = [f"{LEVEL_NAMES[k]} {v}" for k, v in counts.items() if v]
        lines = []
        if parts:
            lines.append("・".join(parts))
        ranked.sort(key=lambda r: (r[0], r[1]))
        for _, _, m in ranked[:2]:
            lines.append(f"〈{m['title']}〉" + (f" {human_left(m['due'], now)}" if m["due"] else ""))
        for c in sorted(today, key=lambda c: c["due"]):
            lines.append(f"今日 {c['due']:%H:%M} {c['title']}")
        msg = "\n".join(lines)
        self.notifier.send("月已升起 · 今日戰況", msg, loud=counts[LIMIT] + counts[OVERDUE] > 0)
        return msg

    # ------------------------------------------------------------ 定時檢查
    def tick(self, now: datetime) -> list[tuple[int, str]]:
        """檢查所有該發的提醒。回傳本次送出的 (item_id, key)。"""
        if self.paused_until and now < self.paused_until:
            return []
        sent: list[tuple[int, str]] = []
        for m in self.db.items(kind="memo", done=False):
            sent += self._memo(m, now)
        for c in self.db.items(kind="cal", done=False):
            sent += self._cal(c, now)
        return sent

    def _fire(self, item_id: int, key: str, now: datetime, title: str, msg: str,
              loud: bool = False) -> list[tuple[int, str]]:
        self.notifier.send(title, msg, loud=loud)
        self.db.mark_notified(item_id, key, now)
        return [(item_id, key)]

    def _memo(self, m: dict, now: datetime) -> list[tuple[int, str]]:
        iid, title, due, created = m["id"], m["title"], m["due"], m["created_at"]
        lv = memo_level(due, now, m["pinned"])
        out: list[tuple[int, str]] = []

        # 升級通知：普通 → 急件 → 限時（新增時就已經是這個等級的，不另外通知）
        if lv in (URGENT, LIMIT):
            key = f"level:{lv}"
            if not self.db.was_notified(iid, key):
                since = level_since(due, lv) if (due and not m["pinned"]) else created
                if since and since > created:
                    out += self._fire(iid, key, now, f"升級為{LEVEL_NAMES[lv]}",
                                      f"〈{title}〉{human_left(due, now) if due else ''}",
                                      loud=lv == LIMIT)
                else:
                    self.db.mark_notified(iid, key, now)

        # 限時：每 2 小時射一支箭（從變成限時的那一刻起算，只補最新的一支）
        if lv == LIMIT:
            start = max(created, due - LIMIT_WINDOW) if (due and not m["pinned"]) else created
            n = int((now - start) / LIMIT_REPEAT)
            key = f"every2h:{n}"
            if n >= 1 and (iid, "level:limit") in out:     # 剛發過「升級為限時」，這一支先不射
                self.db.mark_notified(iid, key, now)
            elif n >= 1 and not self.db.was_notified(iid, key):
                left = human_left(due, now) if due else "尚未設定期限"
                out += self._fire(iid, key, now, f"第 {n} 支箭 · 再提醒",
                                  f"〈{title}〉{left}", loud=True)

        # 逾期：只通知一次
        if lv == OVERDUE and not self.db.was_notified(iid, "overdue"):
            out += self._fire(iid, "overdue", now, "逾期了", f"〈{title}〉{human_left(due, now)}",
                              loud=True)
        return out

    def _cal(self, c: dict, now: datetime) -> list[tuple[int, str]]:
        """行事曆：前一週、前三天、前一天各提醒一次；錯過的只補最近的那一次。"""
        iid, due, created = c["id"], c["due"], c["created_at"]
        if not due or now >= due:
            return []
        latest = None
        for off in CAL_OFFSETS:                     # 7 → 3 → 1，越後面越接近
            point = due - off
            if now >= point:
                latest = (off, point)
        if latest is None:
            return []
        off, point = latest
        days = off.days
        key = f"cal:{days}"
        if self.db.was_notified(iid, key):
            return []
        # 比它更早的提醒點一併標記，避免之後又補發
        for older in CAL_OFFSETS:
            if older > off:
                self.db.mark_notified(iid, f"cal:{older.days}", now)
        if point < created - timedelta(minutes=1):  # 新增時就已經過了這個提醒點
            self.db.mark_notified(iid, key, now)
            return []
        tag = "✿ 特殊日程" if c["cal_level"] == CAL_SPECIAL else "日程提醒"
        return self._fire(iid, key, now, f"{tag} · {CAL_OFFSET_NAMES[days]}",
                          f"〈{c['title']}〉{due:%m/%d %H:%M}")