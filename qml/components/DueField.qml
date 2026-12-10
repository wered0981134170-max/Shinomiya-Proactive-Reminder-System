import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// 期限 / 日期欄位：點一下彈出「月曆 + 時間滾輪」。
//   時間支援 12 小時制（AM / PM）和 24 小時制，偏好存在 Backend.clock24。
//   value 是給 Backend 的文字：「2026/12/05 18:30」，空字串 = 沒有期限。
Item {
    id: root
    property string kind: "memo"
    property bool optional: kind === "memo"          // 備忘錄可以不設期限
    property string value: ""
    readonly property var weekdays: ["日", "一", "二", "三", "四", "五", "六"]

    implicitHeight: 36

    component Tum: Tumbler {
        id: tum
        property var labels: []
        model: labels
        visibleItemCount: 3
        implicitWidth: 52
        implicitHeight: 96
        wrap: true
        delegate: Text {
            required property var modelData
            required property int index
            text: modelData
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 18
            font.bold: true
            font.family: Theme.c.display
            color: Theme.c.cardInk
            opacity: 1.0 - Math.min(1, Math.abs(Tumbler.displacement) / 1.6)
        }
        Rectangle {        // 中間那一格的框
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: parent.height / 3
            color: "transparent"
            radius: 4
            border.color: Theme.c.red
            border.width: 1.5
        }
    }


    // ---------- 文字 ⇄ 日期 ----------
    function pad(n) { return (n < 10 ? "0" : "") + n }
    function parse(text) {
        var m = /^\s*(\d{4})[\/-](\d{1,2})[\/-](\d{1,2})(?:\s+(\d{1,2}):(\d{2}))?\s*$/.exec(text || "")
        if (!m) return null
        var dh = root.kind === "memo" ? 23 : 9, dm = root.kind === "memo" ? 59 : 0
        return { y: +m[1], mo: +m[2], d: +m[3], h: m[4] === undefined ? dh : +m[4], mi: m[5] === undefined ? dm : +m[5] }
    }
    function compose(y, mo, d, h, mi) { return y + "/" + pad(mo) + "/" + pad(d) + " " + pad(h) + ":" + pad(mi) }
    function timeText(h, mi) {
        if (Backend.clock24) return pad(h) + ":" + pad(mi)
        return (h < 12 ? "AM " : "PM ") + (h % 12 === 0 ? 12 : h % 12) + ":" + pad(mi)
    }
    function showText(text) {
        var p = parse(text)
        if (!p) return ""
        var wd = new Date(p.y, p.mo - 1, p.d).getDay()
        return p.y + "/" + pad(p.mo) + "/" + pad(p.d) + "（" + weekdays[wd] + "）  " + timeText(p.h, p.mi)
    }

    // ---------- 欄位本體 ----------
    Rectangle {
        anchors.fill: parent
        radius: 5
        color: Theme.c.panel
        border.color: picker.opened || fieldMa.containsMouse ? Theme.c.red : Theme.c.line
        Behavior on border.color { ColorAnimation { duration: 120 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            spacing: 8
            Icon { width: 16; height: 16; name: "calendar"; color: root.value ? Theme.c.red : Theme.c.faint }
            Text {
                Layout.fillWidth: true
                text: root.value ? root.showText(root.value)
                                 : (root.optional ? "點這裡選期限（可留空）" : "點這裡選日期與時間")
                color: root.value ? Theme.c.ink : Theme.c.faint
                font.pixelSize: 13
                font.bold: root.value !== ""
                elide: Text.ElideRight
            }
        }
        MouseArea {
            id: fieldMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: picker.open()
        }
        Rectangle {          // 清除（只有可留空時）
            visible: root.optional && root.value !== ""
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22; radius: 11
            color: clearMa.containsMouse ? "#33808080" : "transparent"
            Accessible.role: Accessible.Button
            Accessible.name: "清除期限"
            Icon { anchors.centerIn: parent; width: 10; height: 10; stroke: 2; name: "close"; color: Theme.c.faint }
            MouseArea { id: clearMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.value = "" }
        }
        Accessible.role: Accessible.Button
        Accessible.name: (root.kind === "memo" ? "期限 " : "日期 ") + (root.value ? root.showText(root.value) : "未設定")
    }

    // ---------- 彈出的月曆 + 時間 ----------
    Popup {
        id: picker
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 312
        modal: true
        dim: true
        padding: 14
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        // 暫存選擇，按「確定」才寫回
        property int y0: 2026
        property int m0: 1
        property int selY: 2026
        property int selM: 1
        property int selD: 1
        property int hour: 23
        property int minute: 59
        property var cells: Backend.monthCells(y0, m0)

        onAboutToShow: {
            var p = root.parse(root.value)
            if (!p) {
                var now = new Date()
                p = root.parse(now.getFullYear() + "/" + (now.getMonth() + 1) + "/" + now.getDate())
            }
            y0 = p.y; m0 = p.mo
            selY = p.y; selM = p.mo; selD = p.d
            hour = p.h; minute = p.mi
            syncTumblers()
        }

        function shiftMonth(delta) {
            var m = m0 + delta, y = y0
            if (m < 1) { m = 12; y -= 1 }
            if (m > 12) { m = 1; y += 1 }
            y0 = y; m0 = m
        }
        function readTumblers() {
            if (Backend.clock24) hour = hourT.currentIndex
            else hour = hourT.currentIndex % 12 + (ampmT.currentIndex === 1 ? 12 : 0)
            minute = minT.currentIndex
        }
        function syncTumblers() {
            hourT.currentIndex = Backend.clock24 ? hour : hour % 12
            ampmT.currentIndex = hour >= 12 ? 1 : 0
            minT.currentIndex = minute
        }
        function setClock24(v) {
            if (v === Backend.clock24) return
            readTumblers()                      // 先記下目前時間，換完選項後由 onCountChanged 對回去
            Backend.clock24 = v
        }
        function accept() {
            readTumblers()
            root.value = root.compose(selY, selM, selD, hour, minute)
            close()
        }

        background: CardBase { radius: 10 }

        contentItem: ColumnLayout {
            spacing: 8

            // 月份切換
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "‹"; font.pixelSize: 22; font.bold: true; color: Theme.c.cardInk
                    Layout.preferredWidth: 28; horizontalAlignment: Text.AlignHCenter
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.shiftMonth(-1) }
                    Accessible.role: Accessible.Button; Accessible.name: "上個月"
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: picker.y0 + " 年 " + picker.m0 + " 月"
                    font.family: Theme.c.serif; font.weight: Font.Black; font.pixelSize: 16
                    color: Theme.c.cardInk
                }
                Text {
                    text: "›"; font.pixelSize: 22; font.bold: true; color: Theme.c.cardInk
                    Layout.preferredWidth: 28; horizontalAlignment: Text.AlignHCenter
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.shiftMonth(1) }
                    Accessible.role: Accessible.Button; Accessible.name: "下個月"
                }
            }

            // 星期 + 日期格
            Grid {
                Layout.alignment: Qt.AlignHCenter
                columns: 7
                Repeater {
                    model: root.weekdays
                    Text {
                        required property var modelData
                        required property int index
                        width: 40; height: 20
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font.pixelSize: 11; font.bold: true
                        color: index === 0 ? Theme.c.red : Theme.c.cardMuted
                    }
                }
                Repeater {
                    model: picker.cells.slice(0, picker.cells.slice(35).some(function (c) { return c.inMonth }) ? 42 : 35)
                    Item {
                        id: dc
                        required property var modelData
                        readonly property bool picked: modelData.y === picker.selY && modelData.m === picker.selM && modelData.d === picker.selD
                        width: 40; height: 30
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.m + "月" + modelData.d + "日"
                        Rectangle {
                            anchors.centerIn: parent
                            width: 28; height: 28; radius: 14
                            color: dc.picked ? Theme.c.red : (dcMa.containsMouse ? "#22808080" : "transparent")
                            border.color: dc.modelData.isToday && !dc.picked ? Theme.c.red : "transparent"
                            border.width: 1.5
                        }
                        Text {
                            anchors.centerIn: parent
                            text: dc.modelData.d
                            font.pixelSize: 13
                            font.bold: dc.picked || dc.modelData.isToday
                            opacity: dc.modelData.inMonth ? 1 : 0.35
                            color: dc.picked ? "#FFFFFF" : (dc.modelData.sunday ? Theme.c.red : Theme.c.cardInk)
                        }
                        MouseArea {
                            id: dcMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                picker.selY = dc.modelData.y; picker.selM = dc.modelData.m; picker.selD = dc.modelData.d
                                if (!dc.modelData.inMonth) { picker.y0 = dc.modelData.y; picker.m0 = dc.modelData.m }
                            }
                            onDoubleClicked: picker.accept()
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#33808080" }

            // 時間
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Tum {
                    id: hourT
                    labels: Backend.clock24
                            ? Array.from({ length: 24 }, function (_, i) { return root.pad(i) })
                            : ["12", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"]
                    Accessible.name: "小時"
                    onCountChanged: if (picker.opened) Qt.callLater(picker.syncTumblers)   // 12/24 切換後重新對位
                }
                Text { text: ":"; font.pixelSize: 20; font.bold: true; color: Theme.c.cardInk }
                Tum {
                    id: minT
                    labels: Array.from({ length: 60 }, function (_, i) { return root.pad(i) })
                    Accessible.name: "分鐘"
                }
                Tum {
                    id: ampmT
                    visible: !Backend.clock24
                    labels: ["AM", "PM"]
                    wrap: false
                    Accessible.name: "上午或下午"
                }
                Item { Layout.fillWidth: true }
                ColumnLayout {             // 12 / 24 小時制
                    spacing: 4
                    Pill { small: true; text: "12 小時"; checked: !Backend.clock24; onClicked: picker.setClock24(false) }
                    Pill { small: true; text: "24 小時"; checked: Backend.clock24; onClicked: picker.setClock24(true) }
                }
            }

            // 按鈕
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Pill {
                    visible: root.optional
                    text: "不設期限"
                    onClicked: { root.value = ""; picker.close() }
                }
                Item { Layout.fillWidth: true }
                Pill { text: "取消"; onClicked: picker.close() }
                Item {
                    implicitWidth: 64; implicitHeight: 32
                    Accessible.role: Accessible.Button
                    Accessible.name: "確定"
                    Rectangle { anchors.fill: parent; radius: 5; color: Theme.c.btn }
                    Text { anchors.centerIn: parent; text: "確定"; font.pixelSize: 13; font.bold: true; color: Theme.c.btnInk }
                    MouseArea { id: okMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.accept() }
                    scale: okMa.pressed ? 0.94 : 1
                }
            }
        }
    }
}
