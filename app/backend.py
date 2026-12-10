"""QML 和資料之間的橋樑：提供清單模型、統計數字，以及新增 / 完成 / 刪除等操作。"""
from __future__ import annotations

import calendar
import re
from datetime import date, datetime, time, timedelta
from pathlib import Path

from PySide6.QtCore import Property, QObject, QTimer, QUrl, Signal, Slot
from core.db import Database
from core.levels import (CAL_NAMES, CAL_PLAIN, CAL_SPECIAL, LEVEL_NAMES, LIMIT, MEMO_LEVELS,NORMAL, OVERDUE, URGENT, human_left, memo_level)
from core.reminder import ReminderEngine
from .models import DiffListModel
from .system import make_round_avatar, set_autostart
from .theme import Theme

RANK = {OVERDUE: 0, LIMIT: 1, URGENT: 2, NORMAL: 3}
WEEKDAYS = "月火水木金土日"
# 撲克牌：備忘錄依等級抽牌，行事曆的點數 = 日期
CARD = {LIMIT: ("A", "heart"), URGENT: ("K", "diamond"), NORMAL: ("Q", "spade"), OVERDUE: ("A", "heart")}
CAL_SUIT = {CAL_PLAIN: "club", CAL_SPECIAL: "heart"}
CN_MONTH = "一二三四五六七八九十"
EN_MONTH = "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC".split()   # 不受系統語系影響
EN_WEEKDAY = "MON TUE WED THU FRI SAT SUN".split()


def cn_num(n: int) -> str:
    if n <= 10:
        return CN_MONTH[n - 1]
    if n < 20:
        return "十" + (CN_MONTH[n - 11] if n > 10 else "")
    tens, ones = divmod(n, 10)
    return CN_MONTH[tens - 1] + "十" + (CN_MONTH[ones - 1] if ones else "")


DUE_RE = re.compile(r"^\s*(\d{4})[/-](\d{1,2})[/-](\d{1,2})(?:\s+(\d{1,2}):(\d{2}))?\s*$")


def parse_due(text: str, kind: str) -> datetime | None:
    m = DUE_RE.match(text or "")
    if not m:
        return None
    y, mo, d, hh, mm = m.groups()
    try:
        if hh is None:
            t = time(23, 59) if kind == "memo" else time(9, 0)
        else:
            t = time(int(hh), int(mm))
        return datetime.combine(date(int(y), int(mo), int(d)), t)
    except ValueError:
        return None


def fmt_due(dt: datetime) -> str:
    return dt.strftime("%Y/%m/%d %H:%M")


class Backend(QObject):
    statsChanged = Signal()
    filterChanged = Signal()
    settingsChanged = Signal()
    dataRefreshed = Signal()
    undoable = Signal(str, str, int)
    showPage = Signal(int)

    def __init__(self, db: Database, engine: ReminderEngine, theme: Theme, data_dir: Path,
                 parent=None):
        super().__init__(parent)
        self.db, self.engine, self.theme, self.data_dir = db, engine, theme, data_dir
        self._filter = "all"
        self._stats: dict = {}
        self._avatar_rev = 0
        roles = ["id", "kind", "title", "level", "tag", "dueText", "whenText", "hasCheck",
                 "pinned", "group", "doneTime", "rank", "suit"]
        self._today = DiffListModel(roles, self)
        self._memo = DiffListModel(roles, self)
        self._done = DiffListModel(roles, self)
        self.refresh()

        self._timer = QTimer(self)
        self._timer.timeout.connect(self._on_timer)
        self._timer.start(30_000)

    # ================================================================ 清單
    def _get_today(self):
        return self._today

    def _get_memo(self):
        return self._memo

    def _get_done(self):
        return self._done

    todayModel = Property(QObject, _get_today, constant=True)
    memoModel = Property(QObject, _get_memo, constant=True)
    doneModel = Property(QObject, _get_done, constant=True)

    def _memo_row(self, m: dict, now: datetime) -> dict:
        lv = memo_level(m["due"], now, m["pinned"])
        due = m["due"]
        if due is None:
            due_text = "未設期限"
            when = "—"
        else:
            when = self._when(due, now)
            if lv == OVERDUE:
                due_text = human_left(due, now)
            elif lv == NORMAL:
                due_text = when
            else:
                due_text = f"{when} 前 · {human_left(due, now)}"
        if m["pinned"]:
            due_text += " · 釘選"
        return {"id": m["id"], "kind": "memo", "title": m["title"], "level": lv,
                "tag": LEVEL_NAMES[lv], "dueText": due_text, "whenText": when,
                "hasCheck": m["has_check"], "pinned": bool(m["pinned"]), "group": "", "doneTime": "",
                "rank": CARD[lv][0], "suit": CARD[lv][1]}

    @staticmethod
    def _when(dt: datetime, now: datetime) -> str:
        if dt.date() == now.date():
            return f"今天 {dt:%H:%M}"
        if dt.date() == now.date() + timedelta(days=1):
            return f"明天 {dt:%H:%M}"
        return dt.strftime("%m/%d") + ("" if dt.time() in (time(23, 59), time(0, 0)) else f" {dt:%H:%M}")

    def refresh(self) -> None:
        now = datetime.now()
        memos = self.db.items(kind="memo", done=False)
        rows = [self._memo_row(m, now) for m in memos]
        rows.sort(key=lambda r: (RANK[r["level"]], self._due_of(r["id"], memos)))
        self._today.set_rows(rows)

        # 備忘錄頁：備忘錄 + 今天以後的行事曆，依日期混排
        start = datetime.combine(now.date(), time())
        mixed = []
        for m in memos:
            mixed.append((m["due"] or datetime.max, self._memo_row(m, now)))
        for c in self.db.items(kind="cal", done=False):
            if c["due"] and c["due"] >= start:
                mixed.append((c["due"], {
                    "id": c["id"], "kind": "cal", "title": c["title"], "level": c["cal_level"],
                    "tag": "特殊" if c["cal_level"] == CAL_SPECIAL else "日程",
                    "dueText": CAL_NAMES[c["cal_level"]], "whenText": self._when(c["due"], now),
                    "hasCheck": False, "pinned": False, "group": "", "doneTime": "",
                    "rank": str(c["due"].day), "suit": CAL_SUIT.get(c["cal_level"], "club")}))
        mixed.sort(key=lambda x: x[0])
        if self._filter != "all":
            mixed = [x for x in mixed if x[1]["kind"] == self._filter]
        self._memo.set_rows([r for _, r in mixed])

        # 備忘錄の敗北：完成的，依完成時間分組
        done = sorted(self.db.items(kind="memo", done=True), key=lambda m: m["done_at"], reverse=True)
        drows = []
        for m in done:
            d = m["done_at"].date()
            group = ("今天" if d == now.date() else "昨天" if d == now.date() - timedelta(days=1)
                     else d.strftime("%m/%d"))
            lv = memo_level(m["due"], m["done_at"], m["pinned"])
            drows.append({"id": m["id"], "kind": "memo", "title": m["title"], "level": lv,
                          "tag": LEVEL_NAMES[lv], "dueText": "", "whenText": "", "hasCheck": True,
                          "pinned": False, "group": group, "doneTime": m["done_at"].strftime("%H:%M"),
                          "rank": CARD[lv][0], "suit": CARD[lv][1]})
        self._done.set_rows(drows)

        counts = {k: 0 for k in RANK}
        for r in rows:
            counts[r["level"]] += 1
        done_today = sum(1 for m in done if m["done_at"].date() == now.date())
        this_month = sum(1 for m in done if (m["done_at"].year, m["done_at"].month) == (now.year, now.month))
        self._stats = {
            **counts,
            "remaining": len(rows), "doneToday": done_today, "doneMonth": this_month,
            "total": len(rows) + done_today,
            "dateText": f"{cn_num(now.month)}月{cn_num(now.day)}日 · {WEEKDAYS[now.weekday()]}曜",
            "dateEn": f"{EN_MONTH[now.month - 1]} {now.day:02d} · {EN_WEEKDAY[now.weekday()]}",
            "year": now.year, "month": now.month, "day": now.day,
        }
        self.statsChanged.emit()
        self.dataRefreshed.emit()

    @staticmethod
    def _due_of(item_id: int, memos: list[dict]) -> datetime:
        for m in memos:
            if m["id"] == item_id:
                return m["due"] or datetime.max
        return datetime.max

    def _on_timer(self) -> None:
        self.refresh()
        self.engine.tick(datetime.now())

    def _get_stats(self):
        return self._stats

    stats = Property("QVariantMap", _get_stats, notify=statsChanged)

    def _get_filter(self):
        return self._filter

    def _set_filter(self, f: str):
        if f in ("all", "memo", "cal") and f != self._filter:
            self._filter = f
            self.filterChanged.emit()
            self.refresh()

    memoFilter = Property(str, _get_filter, _set_filter, notify=filterChanged)

    # ================================================================ 操作
    @Slot(str, str, str, str, str, bool, result=str)
    def addItem(self, kind, title, due_text, cal_level, pinned, has_check):  # noqa: N802
        title = (title or "").strip()
        if not title:
            return "請先寫下內容"
        due = parse_due(due_text, kind) if due_text.strip() else None
        if due_text.strip() and due is None:
            return "日期格式看不懂，請寫成 2026/12/05 09:00"
        if kind == "cal":
            if due is None:
                return "行事曆需要日期"
            self.db.add_item("cal", title, due, cal_level=cal_level if cal_level in CAL_NAMES else CAL_PLAIN,
                             has_check=False)
        else:
            self.db.add_item("memo", title, due, pinned=pinned if pinned in MEMO_LEVELS else None,
                             has_check=has_check)
        self.refresh()
        self.engine.tick(datetime.now())
        return ""

    @Slot(int)
    def complete(self, item_id):
        item = self.db.get(item_id)
        if not item:
            return
        self.db.set_done(item_id, datetime.now().replace(microsecond=0))
        self.refresh()
        self.undoable.emit(f"已命中〈{item['title']}〉", "done", item_id)

    @Slot(int)
    def uncomplete(self, item_id):
        self.db.set_done(item_id, None)
        self.refresh()

    @Slot(int)
    def deleteItem(self, item_id):  # noqa: N802
        item = self.db.get(item_id)
        if not item:
            return
        self.db.set_deleted(item_id, True)
        self.refresh()
        self.undoable.emit(f"已刪除〈{item['title']}〉", "delete", item_id)

    @Slot(str, int)
    def undo(self, action, item_id):
        if action == "done":
            self.db.set_done(item_id, None)
        elif action == "delete":
            self.db.set_deleted(item_id, False)
        self.refresh()

    @Slot(int)
    def pauseReminders(self, minutes):  # noqa: N802
        self.engine.paused_until = datetime.now() + timedelta(minutes=minutes)

    # ================================================================ 新增頁輔助
    @Slot(str, str, result="QVariantMap")
    def previewLevel(self, due_text, pinned):  # noqa: N802
        """新增頁即時顯示：輸入期限後自動算出的等級。"""
        now = datetime.now()
        due = parse_due(due_text, "memo") if due_text.strip() else None
        if due_text.strip() and due is None:
            return {"ok": False, "level": NORMAL, "text": "日期格式：2026/12/05 09:00"}
        auto = memo_level(due, now)
        lv = memo_level(due, now, pinned if pinned in MEMO_LEVELS else None)
        if due is None:
            text = "沒有期限 → 普通"
        else:
            text = f"自動：{LEVEL_NAMES[auto]}（{human_left(due, now)}）"
        if lv != auto:
            text += f" → 釘選為{LEVEL_NAMES[lv]}"
        return {"ok": True, "level": lv, "auto": auto, "text": text}

    @Slot(str, str, result=str)
    def quickDue(self, which, kind):  # noqa: N802
        now = datetime.now()
        default_t = time(23, 59) if kind == "memo" else time(9, 0)
        if which == "today":
            dt = datetime.combine(now.date(), default_t)
        elif which == "tomorrow":
            dt = datetime.combine(now.date() + timedelta(days=1), default_t)
        elif which == "3days":
            dt = datetime.combine(now.date() + timedelta(days=3), default_t)
        elif which == "week":
            dt = datetime.combine(now.date() + timedelta(days=7), default_t)
        else:
            return ""
        return fmt_due(dt)

    # ================================================================ 月曆
    @Slot(int, int, result="QVariantList")
    def monthCells(self, year, month):  # noqa: N802
        """固定 6 週 × 7 天，週日開頭。"""
        today = date.today()
        cal = calendar.Calendar(firstweekday=6)
        days = list(cal.itermonthdates(year, month))
        while len(days) < 42:
            days.append(days[-1] + timedelta(days=1))
        events: dict[date, set] = {}
        for c in self.db.items(kind="cal"):
            if c["due"]:
                events.setdefault(c["due"].date(), set()).add(c["cal_level"])
        cells = []
        for i, d in enumerate(days[:42]):
            lv = events.get(d, set())
            cells.append({"y": d.year, "m": d.month, "d": d.day, "inMonth": d.month == month,
                          "isToday": d == today, "plain": CAL_PLAIN in lv,
                          "special": CAL_SPECIAL in lv, "sunday": i % 7 == 0, "saturday": i % 7 == 6})
        return cells

    @Slot(int, int, int, result="QVariantList")
    def eventsOn(self, y, m, d):  # noqa: N802
        target = date(y, m, d)
        out = [{"id": c["id"], "title": c["title"], "time": c["due"].strftime("%H:%M"),
                "level": c["cal_level"], "name": CAL_NAMES[c["cal_level"]],
                "rank": str(c["due"].day), "suit": CAL_SUIT.get(c["cal_level"], "club")}
               for c in self.db.items(kind="cal") if c["due"] and c["due"].date() == target]
        return sorted(out, key=lambda e: e["time"])

    @Slot(int, int, int, result=str)
    def dateText(self, y, m, d):  # noqa: N802
        return fmt_due(datetime(y, m, d, 9, 0))

    # ================================================================ 個人化
    def _get_avatar(self) -> str:
        p = self.data_dir / "avatar.png"
        return QUrl.fromLocalFile(str(p)).toString() + f"?v={self._avatar_rev}" if p.exists() else ""

    avatarUrl = Property(str, _get_avatar, notify=settingsChanged)

    @Slot(str, result=bool)
    def setAvatar(self, file_url):  # noqa: N802
        src = QUrl(file_url).toLocalFile() or file_url
        ok = make_round_avatar(src, self.data_dir / "avatar.png")
        if ok:
            self._avatar_rev += 1
            self.settingsChanged.emit()
        return ok

    @Slot()
    def clearAvatar(self):  # noqa: N802
        p = self.data_dir / "avatar.png"
        if p.exists():
            p.unlink()
        self._avatar_rev += 1
        self.settingsChanged.emit()

    def _flag(self, key: str, default: bool) -> bool:
        return self.db.setting(key, "1" if default else "0") == "1"

    def _get_topmost(self):
        return self._flag("topmost", True)

    def _set_topmost(self, v):
        self.db.set_setting("topmost", "1" if v else "0")
        self.settingsChanged.emit()

    topmost = Property(bool, _get_topmost, _set_topmost, notify=settingsChanged)

    def _get_autostart(self):
        return self._flag("autostart", False)

    def _set_autostart(self, v):
        set_autostart(bool(v))
        self.db.set_setting("autostart", "1" if v else "0")
        self.settingsChanged.emit()

    autostart = Property(bool, _get_autostart, _set_autostart, notify=settingsChanged)

    def _get_opacity(self):
        return float(self.db.setting("opacity", "0.96"))

    def _set_opacity(self, v):
        self.db.set_setting("opacity", f"{max(0.4, min(1.0, float(v))):.2f}")
        self.settingsChanged.emit()

    opacity = Property(float, _get_opacity, _set_opacity, notify=settingsChanged)

    @Slot(str)
    def setMode(self, mode):  # noqa: N802
        self.theme.mode = mode
        self.db.set_setting("mode", self.theme.mode)

    @Slot()
    def toggleMode(self):  # noqa: N802
        self.setMode("sunny" if self.theme.mode == "ice" else "ice")