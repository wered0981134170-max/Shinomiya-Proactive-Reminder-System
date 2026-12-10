"""通知出口：Windows 上用 winotify 發 Toast，其他平台（或沒裝 winotify）只印在終端機。"""
from __future__ import annotations

import sys
from dataclasses import dataclass

try:  # winotify 只在 Windows 上有用
    from winotify import Notification, audio  # type: ignore
except Exception:  # noqa: BLE001
    Notification = None
    audio = None

APP_ID = "輝夜備忘"


@dataclass
class Notifier:
    app_id: str = APP_ID
    icon_path: str = ""

    @property
    def native(self) -> bool:
        return Notification is not None and sys.platform == "win32"

    def send(self, title: str, msg: str, *, loud: bool = False) -> None:
        if not self.native:
            print(f"[通知] {title} — {msg}")
            return
        toast = Notification(
            app_id=self.app_id,
            title=title,
            msg=msg,
            icon=self.icon_path,            # winotify 需要絕對路徑
            duration="long" if loud else "short",
        )
        toast.set_audio(audio.Reminder if loud else audio.Default, loop=False)
        try:
            toast.show()
        except Exception as exc:  # noqa: BLE001  通知失敗不該讓程式倒下
            print(f"[通知失敗] {exc}")
