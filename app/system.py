"""和作業系統打交道的小工具：資料夾、開機自動啟動、程式圖示。"""
from __future__ import annotations

import os
import sys
from pathlib import Path

from PySide6.QtCore import QRectF, Qt
from PySide6.QtGui import QIcon, QPainter, QPainterPath, QPixmap

APP_DIR_NAME = "KaguyaMemo"
RUN_KEY = r"Software\Microsoft\Windows\CurrentVersion\Run"
RUN_NAME = "KaguyaMemo"


def data_dir() -> Path:
    base = os.environ.get("APPDATA") or str(Path.home() / ".local" / "share")
    p = Path(base) / APP_DIR_NAME
    p.mkdir(parents=True, exist_ok=True)
    return p


def launch_command() -> str:
    """開機自動啟動時要執行的指令。打包成 exe 後就是 exe 本身。"""
    if getattr(sys, "frozen", False):
        return f'"{sys.executable}"'
    exe = Path(sys.executable)
    pyw = exe.with_name("pythonw.exe")           # 用 pythonw 才不會跳出黑色主控台
    main = Path(__file__).resolve().parent.parent / "main.py"
    return f'"{pyw if pyw.exists() else exe}" "{main}"'


def set_autostart(enabled: bool) -> bool:
    """寫入 / 移除 HKCU 的 Run 機碼（不需要系統管理員權限）。非 Windows 直接略過。"""
    if sys.platform != "win32":
        return False
    import winreg
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN_KEY, 0, winreg.KEY_SET_VALUE) as key:
        if enabled:
            winreg.SetValueEx(key, RUN_NAME, 0, winreg.REG_SZ, launch_command())
        else:
            try:
                winreg.DeleteValue(key, RUN_NAME)
            except FileNotFoundError:
                pass
    return True


# 程式圖示：專案根目錄的 shinomiya.png
ICON_FILE = Path(__file__).resolve().parent.parent / "shinomiya.png"


def app_icon() -> QIcon:
    return QIcon(str(ICON_FILE))


def save_icon_png(path: Path) -> str:
    """複製一份 128×128 的圖示給 Windows 通知用（winotify 要絕對路徑）。找不到圖就回傳空字串。"""
    pm = QPixmap(str(ICON_FILE))
    if pm.isNull():
        return ""
    pm.scaled(128, 128, Qt.KeepAspectRatio, Qt.SmoothTransformation).save(str(path), "PNG")
    return str(path.resolve())


def make_round_avatar(src: str, dst: Path, size: int = 256) -> bool:
    """把使用者上傳的圖片置中裁成圓形 PNG。"""
    img = QPixmap(src)
    if img.isNull():
        return False
    side = min(img.width(), img.height())
    img = img.copy((img.width() - side) // 2, (img.height() - side) // 2, side, side)
    img = img.scaled(size, size, Qt.KeepAspectRatioByExpanding, Qt.SmoothTransformation)
    out = QPixmap(size, size)
    out.fill(Qt.transparent)
    p = QPainter(out)
    p.setRenderHint(QPainter.Antialiasing)
    path = QPainterPath()
    path.addEllipse(QRectF(0, 0, size, size))
    p.setClipPath(path)
    p.drawPixmap(0, 0, img)
    p.end()
    return out.save(str(dst), "PNG")
