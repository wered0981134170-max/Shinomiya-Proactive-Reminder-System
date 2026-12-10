"""輝夜備忘 — 便利貼式的備忘錄 / 行事曆。

    python main.py              一般啟動（關閉視窗會縮到系統匣，繼續在背景提醒）
    python main.py --remind-once
                                不開介面，只檢查一次提醒就結束（給 Windows 工作排程器用）
"""
from __future__ import annotations

import argparse
import sys
from datetime import datetime
from pathlib import Path

from core.db import Database
from core.notifier import Notifier
from core.reminder import ReminderEngine

HERE = Path(__file__).resolve().parent
INSTANCE_KEY = "KaguyaMemo-single-instance"


def remind_once(data: Path) -> int:
    """工作排程器模式：不需要 Qt 介面。"""
    db = Database(data / "kaguya.db")
    notifier = Notifier(icon_path=str((data / "icon.png").resolve()) if (data / "icon.png").exists() else "")
    engine = ReminderEngine(db, notifier)
    sent = engine.tick(datetime.now())
    print(f"送出 {len(sent)} 則提醒")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="輝夜備忘")
    parser.add_argument("--remind-once", action="store_true", help="只檢查一次提醒就結束")
    args = parser.parse_args()

    from app.system import data_dir
    data = data_dir()
    if args.remind_once:
        return remind_once(data)

    from PySide6.QtCore import QTimer
    from PySide6.QtGui import QAction, QFont, QFontDatabase
    from PySide6.QtNetwork import QLocalServer, QLocalSocket
    from PySide6.QtQml import QQmlApplicationEngine
    from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

    from app.backend import Backend
    from app.system import app_icon, save_icon_png
    from app.theme import Theme

    app = QApplication(sys.argv)
    app.setApplicationName("輝夜備忘")
    app.setOrganizationName("KaguyaMemo")
    app.setQuitOnLastWindowClosed(False)        # 關掉視窗 ≠ 結束程式
    app.setWindowIcon(app_icon())

    # ---- 只允許開一個：第二次啟動時，叫第一個把視窗叫出來 ----
    probe = QLocalSocket()
    probe.connectToServer(INSTANCE_KEY)
    if probe.waitForConnected(300):
        probe.write(b"show")
        probe.waitForBytesWritten(300)
        return 0
    QLocalServer.removeServer(INSTANCE_KEY)
    server = QLocalServer()
    server.listen(INSTANCE_KEY)

    # fonts/ 裡的字型（Playfair Display、Noto…）要在建立 Theme 之前載入，Theme 才挑得到
    for f in sorted((HERE / "fonts").glob("*")):
        if f.suffix.lower() in (".ttf", ".otf", ".ttc"):
            QFontDatabase.addApplicationFont(str(f))

    db = Database(data / "kaguya.db")
    notifier = Notifier(icon_path=save_icon_png(data / "icon.png"))
    engine = ReminderEngine(db, notifier)
    theme = Theme(db.setting("mode", "ice"))
    app.setFont(QFont(theme.c["sans"], 10))       # 一般文字預設字型
    backend = Backend(db, engine, theme, data)

    qml = QQmlApplicationEngine()
    qml.rootContext().setContextProperty("Backend", backend)
    qml.rootContext().setContextProperty("Theme", theme)
    qml.load(str(HERE / "qml" / "Main.qml"))
    if not qml.rootObjects():
        print("QML 載入失敗")
        return 1
    win = qml.rootObjects()[0]

    def show_window(page: int = -1):
        if page >= 0:
            backend.showPage.emit(page)
        win.showNormal()                        # show() 不會把縮小到工作列的視窗還原
        win.raise_()
        win.requestActivate()

    def on_new_connection():
        sock = server.nextPendingConnection()
        sock.readyRead.connect(lambda: show_window())

    server.newConnection.connect(on_new_connection)

    # ---- 系統匣 ----
    tray = QSystemTrayIcon(app_icon(), app)
    tray.setToolTip("輝夜備忘")
    menu = QMenu()
    for text, fn in [
        ("顯示便利貼", lambda: show_window()),
        ("新增一則", lambda: show_window(5)),
        (None, None),
        ("暫停提醒 1 小時", lambda: backend.pauseReminders(60)),
        ("切換模式（冰輝夜 / 小輝夜）", backend.toggleMode),
        (None, None),
        ("結束", app.quit),
    ]:
        if text is None:
            menu.addSeparator()
            continue
        act = QAction(text, menu)
        act.triggered.connect(fn)
        menu.addAction(act)
    tray.setContextMenu(menu)
    tray.activated.connect(
        lambda reason: show_window() if reason in (QSystemTrayIcon.Trigger, QSystemTrayIcon.DoubleClick) else None)
    tray.show()

    # ---- 開機通知 + 補發錯過的提醒（稍等一下，讓視窗先出來）----
    def on_boot():
        now = datetime.now()
        engine.boot_summary(now)
        engine.tick(now)

    QTimer.singleShot(1500, on_boot)

    code = app.exec()
    server.close()
    return code


if __name__ == "__main__":
    sys.exit(main())

