"""主題：所有顏色、圓角、動畫速度都在這裡。QML 透過 Theme.c.<名稱> 取用。

切換模式時只換一份字典並發出 changed，QML 那邊的 Behavior/ColorAnimation
會讓整個介面平滑漸變過去。

兩種模式（和 QML 一致）：
    ice   冰輝夜：深色 · 夜の賭場
    sunny 小輝夜：淺色 · 夕焼け風船
"""
from __future__ import annotations

from PySide6.QtCore import Property, QObject, Signal, Slot
from PySide6.QtGui import QFontDatabase

MODES = ("ice", "sunny")
LEGACY = {"cute": "sunny"}          # 舊版資料庫存的是 cute

# 不隨模式改變的語意色（使用者指定）
FIXED = {
    "ink0": "#1A1A1F",      # 墨黑
    "gold": "#C9A24D",      # 金
    "wine": "#8C1C2B",      # 深酒紅
    "ivory": "#F5F0E6",     # 象牙白
    "iceBlue": "#5B7A99",   # 冷灰藍
    "pink": "#F6C1CC",      # 粉嫩色
    "sakura": "#E8A0B0",    # 害羞櫻色
    # 等級 → 主色
    "limit": "#8C1C2B", "urgent": "#C9A24D", "normal": "#5B7A99", "overdue": "#8C1C2B",
    "plain": "#F5F0E6", "special": "#F6C1CC",
    # 牌面上的花色顏色（牌面一律是淺色，所以兩種模式共用）
    "suit_limit": "#C4283C",    # A♥ 限時
    "suit_urgent": "#B8892E",   # K♦ 急件
    "suit_normal": "#2B3A4A",   # Q♠ 普通
    "suit_overdue": "#8C1C2B",  # A♥ 逾期
    "suit_plain": "#1A1A1F",    # ♣ 日程
    "suit_special": "#E0577A",  # ♥ 特殊日程
    # 側欄兩種模式都一樣：黑底紅線
    "railBg": "#120A0D", "railLine": "#C4283C", "railInk": "#E8DCD0", "railActive": "#F5F0E6",
}

ICE = {
    "mode": "ice", "modeName": "冰輝夜", "dark": True,
    "bg": "#1A0D12", "panel": "#22121A", "line": "#4A2630",
    "ink": "#F5F0E6", "sub": "#C9B8B0", "faint": "#8A7A7E",
    "accent": "#F6A3B4", "red": "#C4283C", "moon": "#C9A24D",
    "card": "#F5F0E6", "specialCard": "#FBE3EA", "cardInk": "#1A0D12", "cardMuted": "#7A6A6E",
    "stamp": "#C4283C", "hardShadow": True, "shadow": "#8C1C2B",
    "btn": "#C4283C", "btnInk": "#FFFFFF", "btnShadow": "#5A0F1A",
    "checkA": "#2A1218", "checkB": "#3A1620",
    "titleShadow": "#C4283C", "ribbonTop": 34, "ribbonH": 14, "ribbonAngle": -4,
    "radius": 4, "cardRadius": 6, "pillRadius": 4, "windowRadius": 10,
    "anim": 160, "bounce": False,
}

SUNNY = {
    "mode": "sunny", "modeName": "小輝夜", "dark": False,
    "bg": "#F2AEB7", "panel": "#FFF6F2", "line": "#E8B4BF",
    "ink": "#3A1A22", "sub": "#7A4A55", "faint": "#A07A84",
    "accent": "#8C1C2B", "red": "#D92B3A", "moon": "#FBE9A6",
    "card": "#FFFDFB", "specialCard": "#FFE8EE", "cardInk": "#3A1A22", "cardMuted": "#9A7A82",
    "stamp": "#D92B3A", "hardShadow": False, "shadow": "#B0607A",
    "btn": "#D92B3A", "btnInk": "#FFFFFF", "btnShadow": "#8C1C2B",
    "checkA": "#FFF4F4", "checkB": "#F9D5DC",
    "titleShadow": "#FFFFFF", "ribbonTop": 40, "ribbonH": 10, "ribbonAngle": -2,
    "radius": 14, "cardRadius": 16, "pillRadius": 999, "windowRadius": 18,
    "anim": 260, "bounce": True,
}


def _pick_font(*candidates: str) -> str:
    have = set(QFontDatabase.families())
    for c in candidates:
        if c in have:
            return c
    return candidates[-1]


def normalize_mode(mode: str | None) -> str:
    mode = LEGACY.get(mode or "", mode)
    return mode if mode in MODES else "ice"


class Theme(QObject):
    changed = Signal()

    def __init__(self, mode: str = "ice", parent=None):
        super().__init__(parent)
        self._mode = normalize_mode(mode)
        # 有裝 Noto / Playfair 就用；Windows 預設退回標楷體 / 微軟正黑體 / Georgia
        self._fonts = {
            "serif": _pick_font("Noto Serif TC", "Noto Serif CJK TC", "DFKai-SB", "標楷體", "serif"),
            "sans": _pick_font("Noto Sans TC", "Noto Sans CJK TC", "Microsoft JhengHei UI",
                               "Microsoft JhengHei", "sans-serif"),
            "display": _pick_font("Playfair Display", "Georgia", "Times New Roman", "serif"),
        }

    def _get_c(self) -> dict:
        base = ICE if self._mode == "ice" else SUNNY
        return {**FIXED, **base, **self._fonts}

    c = Property("QVariantMap", _get_c, notify=changed)

    def _get_mode(self) -> str:
        return self._mode

    def _set_mode(self, mode: str) -> None:
        mode = normalize_mode(mode)
        if mode != self._mode:
            self._mode = mode
            self.changed.emit()

    mode = Property(str, _get_mode, _set_mode, notify=changed)

    @Slot()
    def toggle(self) -> None:
        self._set_mode("sunny" if self._mode == "ice" else "ice")
