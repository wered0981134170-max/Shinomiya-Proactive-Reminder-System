import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "components"
import "pages"

// 輝夜備忘：440 × 680 的便利貼視窗
ApplicationWindow {
    id: win
    width: 440
    height: 680
    minimumWidth: 440
    maximumWidth: 440
    minimumHeight: 560
    visible: true
    title: "輝夜備忘"
    color: "transparent"
    opacity: Backend.opacity
    flags: Qt.Window | Qt.FramelessWindowHint | (Backend.topmost ? Qt.WindowStaysOnTopHint : 0)

    // 0 本日の勝敗　1 行事曆　2 備忘錄　3 備忘錄の敗北　4 個人化　5 新增一則
    property int page: 0
    function go(p) {
        page = p                    // 直接換頁，不播過場動畫
    }

    onClosing: (close) => {          // ✕ = 收到系統匣，不結束
        close.accepted = false
        win.hide()
    }

    Shortcut { sequence: "Ctrl+N"; onActivated: { addPage.reset(); win.go(5) } }

    Connections {
        target: Backend
        function onUndoable(msg, action, id) { toast.show(msg, action, id) }
        function onShowPage(p) {
            if (p === 5) addPage.reset()
            win.page = p
        }
    }

    Item {
        id: frame
        anchors.fill: parent
        clip: true

        Background { anchors.fill: parent }        // 冰輝夜 / 小輝夜 的背景（交叉淡入淡出）

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rail {
                Layout.preferredWidth: 72
                Layout.fillHeight: true
                current: win.page
                onNavigate: (p) => win.go(p)
            }

            Item {
                id: content
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                TitleBar {
                    id: titleBar
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                }

                StackLayout {
                    anchors.top: titleBar.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    currentIndex: win.page

                    TodayPage { onAddRequested: { addPage.reset(); win.go(5) } }
                    CalendarPage { onAddOn: (d) => { addPage.reset(d, "cal"); win.go(5) } }
                    MemoPage { onAddRequested: { addPage.reset(); win.go(5) } }
                    DonePage {}
                    PersonalPage {}
                    AddPage {
                        id: addPage
                        onSaved: (k) => win.go(k === "memo" ? 0 : 2)
                        onCancelled: win.go(0)
                    }
                }

                Toast { id: toast }
            }
        }

        Rectangle {                                 // 視窗外框
            anchors.fill: parent
            color: "transparent"
            border.color: Theme.c.railLine
        }
    }
}
