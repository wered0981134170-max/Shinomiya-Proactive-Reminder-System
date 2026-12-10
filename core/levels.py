"""等級判斷：資料庫只存期限，等級在需要時才依「剩餘時間」算出來。"""
from __future__ import annotations

from datetime import datetime, timedelta

NORMAL = "normal"      # 普通：3 天以上（冷灰藍）
URGENT = "urgent"      # 急件：3 天內（金）
LIMIT = "limit"        # 限時：24 小時內（深酒紅）
OVERDUE = "overdue"    # 逾期

MEMO_LEVELS = (NORMAL, URGENT, LIMIT)
LEVEL_NAMES = {NORMAL: "普通", URGENT: "急件", LIMIT: "限時", OVERDUE: "逾期"}

URGENT_WINDOW = timedelta(days=3)
LIMIT_WINDOW = timedelta(hours=24)
LIMIT_REPEAT = timedelta(hours=2)

# 行事曆：一般日程與特殊日程都在前一週、前三天、前一天提醒
CAL_PLAIN = "plain"
CAL_SPECIAL = "special"
CAL_NAMES = {CAL_PLAIN: "日程提醒", CAL_SPECIAL: "特殊日程"}
CAL_OFFSETS = (timedelta(days=7), timedelta(days=3), timedelta(days=1))
CAL_OFFSET_NAMES = {7: "前一週", 3: "前三天", 1: "前一天"}


def memo_level(due: datetime | None, now: datetime, pinned: str | None = None) -> str:
    """依期限自動判斷等級；pinned（手動釘選）優先，但過了期限一律算逾期。"""
    if due is not None and due - now < timedelta(0):
        return OVERDUE
    if pinned in MEMO_LEVELS:
        return pinned
    if due is None:
        return NORMAL
    left = due - now
    if left <= LIMIT_WINDOW:
        return LIMIT
    if left <= URGENT_WINDOW:
        return URGENT
    return NORMAL


def level_since(due: datetime, level: str) -> datetime | None:
    """自動等級「從什麼時候開始」成立。"""
    if level == URGENT:
        return due - URGENT_WINDOW
    if level == LIMIT:
        return due - LIMIT_WINDOW
    if level == OVERDUE:
        return due
    return None


def human_left(due: datetime, now: datetime) -> str:
    """剩餘時間的口語說法，例如「剩 18 小時」「剩 2 天」「逾期 3 小時」。"""
    delta = due - now
    sign_over = delta < timedelta(0)
    delta = abs(delta)
    mins = int(delta.total_seconds() // 60)
    if mins < 60:
        text = f"{max(mins, 1)} 分鐘"
    elif mins < 60 * 24:
        h, m = divmod(mins, 60)
        text = f"{h} 小時" + (f" {m} 分" if h < 3 and m else "")
    else:
        text = f"{mins // (60 * 24)} 天"
    return ("逾期 " if sign_over else "剩 ") + text
