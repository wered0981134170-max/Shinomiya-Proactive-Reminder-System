import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../components"

// 新增一則（抽一張）：步驟 1 寫下來 → 2 備忘錄 / 行事曆 → 3 期限與等級 → 出牌
Item {
    id: add
    signal saved(string kind)
    signal cancelled()

    property string kind: "memo"
    property string pinned: ""            // "" = 依期限自動判斷
    property string calLevel: "plain"
    property bool hasCheck: true
    property string error: ""
    property var preview: Backend.previewLevel(dueField.text, pinned)
    readonly property var cardName: ({ normal: "Q · 普通", urgent: "K · 急件", limit: "A · 限時", overdue: "A · 已逾期" })

    function reset(dateText, presetKind) {
        titleField.text = ""
        kind = presetKind || "memo"
        pinned = ""
        calLevel = "plain"
        hasCheck = true
        error = ""
        dueField.text = dateText || ""
        titleField.forceActiveFocus()
    }
    function save() {
        var err = Backend.addItem(kind, titleField.text, dueField.text, calLevel, pinned, hasCheck)
        if (err) {
            error = err
            shakeErr.restart()
            return
        }
        var k = kind
        reset()
        saved(k)
    }

    Shortcut { sequences: ["Ctrl+Return", "Ctrl+Enter"]; enabled: add.visible; onActivated: add.save() }
    Shortcut { sequence: "Escape"; enabled: add.visible; onActivated: add.cancelled() }

    // 步驟標題：編號是一張小牌
    component Step: RowLayout {
        id: st
        property string num
        property string label
        spacing: 7
        CardBase {
            implicitWidth: 18; implicitHeight: 24
            radius: 3; dx: 2; dy: 2
            rotation: -6
            Text { anchors.centerIn: parent; text: st.num; font.family: Theme.c.display; font.weight: Font.Black; font.pixelSize: 14; color: Theme.c.red }
        }
        Text { text: st.label; font.pixelSize: 12; font.weight: Font.Black; color: Theme.c.accent }
    }

    // 「備忘錄 / 行事曆」兩張大牌：選中的那張抬起來、歪一下
    component TypeCard: Item {
        id: tc
        property string key
        property string label
        property string desc
        property string rank
        property string suit
        property color suitColor
        property real tiltOn: -3
        readonly property bool on: add.kind === key
        Layout.fillWidth: true
        implicitHeight: 60
        opacity: on ? 1 : 0.62
        rotation: on ? tiltOn : -tiltOn * 0.6
        Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        transform: Translate { y: tc.on ? -4 : 0; Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutBack } } }
        Accessible.role: Accessible.RadioButton
        Accessible.name: label
        Accessible.checked: on
        CardBase {
            anchors.fill: parent
            radius: 8
            borderWidth: 2
            borderColor: tc.on ? Theme.c.red : "transparent"
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                spacing: 10
                ColumnLayout {
                    spacing: 0
                    Text { Layout.alignment: Qt.AlignHCenter; text: tc.rank; font.family: Theme.c.display; font.weight: Font.Black; font.pixelSize: 18; color: tc.suitColor }
                    Suit { Layout.alignment: Qt.AlignHCenter; width: 12; height: 12; suit: tc.suit; color: tc.suitColor }
                }
                ColumnLayout {
                    spacing: 0
                    Text { text: tc.label; font.family: Theme.c.serif; font.weight: Font.Black; font.pixelSize: 17; color: Theme.c.cardInk }
                    Text { text: tc.desc; font.pixelSize: 11; color: Theme.c.cardMuted }
                }
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { add.kind = tc.key; add.error = "" } }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 16
        spacing: 9

        PageHeader {
            Layout.fillWidth: true
            eyebrow: "DRAW A CARD · 抽一張"
            title: "新增一則"
            Item {                     // ‹ 返回（一張小牌，蓋在背景的飄牌上面也看得到）
                anchors.right: parent.right
                anchors.rightMargin: 6
                y: 2
                width: 54; height: 24
                rotation: 4
                Accessible.role: Accessible.Button
                Accessible.name: "返回"
                CardBase {
                    anchors.fill: parent
                    radius: 4; dx: 2; dy: 2
                    Text { anchors.centerIn: parent; text: "‹ 返回"; font.pixelSize: 12; font.bold: true; color: Theme.c.cardInk }
                }
                MouseArea { id: backMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: add.cancelled() }
                scale: backMa.pressed ? 0.92 : 1
            }
        }

        Step { num: "1"; label: "寫下來" }
        CardBase {
            Layout.fillWidth: true
            Layout.rightMargin: 4
            implicitHeight: 58
            rotation: -0.6
            TextArea {
                id: titleField
                anchors.fill: parent
                placeholderText: "要記下什麼？"
                placeholderTextColor: "#8A7A7E"
                wrapMode: TextEdit.Wrap
                font.pixelSize: 15
                color: Theme.c.cardInk
                background: null
                Accessible.name: "內容"
            }
        }

        Step { num: "2"; label: "這是什麼？" }
        RowLayout {
            spacing: 12
            TypeCard { key: "memo"; label: "備忘錄"; desc: "待辦 · 點愛心完成"; rank: "A"; suit: "heart"; suitColor: Theme.c.suit_limit; tiltOn: -3 }
            TypeCard { key: "cal"; label: "行事曆"; desc: "某天某時"; rank: "14"; suit: "club"; suitColor: Theme.c.suit_plain; tiltOn: 3 }
        }

        Step { num: "3"; label: add.kind === "memo" ? "期限與等級" : "日期與種類" }
        RowLayout {
            spacing: 5
            TextField {
                id: dueField
                Layout.fillWidth: true
                placeholderText: add.kind === "memo" ? "期限（可留空）2026/12/05 18:00" : "日期 2026/12/24 18:00"
                placeholderTextColor: Theme.c.faint
                font.pixelSize: 13
                color: Theme.c.ink
                Accessible.name: add.kind === "memo" ? "期限" : "日期"
                background: Rectangle {
                    radius: 5
                    color: Theme.c.panel
                    border.color: dueField.activeFocus ? Theme.c.red : Theme.c.line
                }
            }
            Repeater {
                model: [{ k: "tomorrow", t: "明天" }, { k: "3days", t: "3 天後" }, { k: "week", t: "下週" }]
                Pill { required property var modelData; small: true; text: modelData.t; onClicked: dueField.text = Backend.quickDue(modelData.k, add.kind) }
            }
        }

        // 備忘錄：依期限自動抽牌，也可以釘選
        Text {
            visible: add.kind === "memo"
            text: add.preview.ok
                  ? (add.pinned ? "已釘選 → " : "自動判斷 → ") + "抽到 " + add.cardName[add.preview.level] + (dueField.text ? "（" + add.preview.text.replace(/^.*（|）.*$/g, "") + "）" : "")
                  : add.preview.text
            font.pixelSize: 12
            font.bold: true
            color: add.preview.ok ? Theme.c.accent : Theme.c.red
        }
        RowLayout {
            visible: add.kind === "memo"
            spacing: 6
            Repeater {
                model: [{ k: "", t: "自動", s: "spade", c: Theme.c.faint }, { k: "limit", t: "限時", s: "heart", c: Theme.c.suit_limit },
                        { k: "urgent", t: "急件", s: "diamond", c: Theme.c.urgent }, { k: "normal", t: "普通", s: "spade", c: Theme.c.normal }]
                Pill {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.t
                    suit: modelData.s
                    suitColor: modelData.c
                    checked: add.pinned === modelData.k
                    onClicked: add.pinned = modelData.k
                }
            }
        }
        RowLayout {
            visible: add.kind === "memo"
            spacing: 4
            HeartCheck { size: 20; checked: add.hasCheck; label: "加上打勾欄"; onClicked: add.hasCheck = !add.hasCheck }
            Text { text: "加上打勾欄（點愛心完成）"; font.pixelSize: 12; color: Theme.c.sub }
        }

        // 行事曆：兩種等級
        RowLayout {
            visible: add.kind === "cal"
            spacing: 6
            Pill { Layout.fillWidth: true; text: "日程提醒"; suit: "club"; suitColor: add.calLevel === "plain" ? Theme.c.suit_plain : Theme.c.ink; checked: add.calLevel === "plain"; onClicked: add.calLevel = "plain" }
            Pill { Layout.fillWidth: true; text: "特殊日程"; suit: "heart"; suitColor: "#F27C95"; checked: add.calLevel === "special"; tiltOn: 2; onClicked: add.calLevel = "special" }
        }
        Text { visible: add.kind === "cal"; text: "前一週、前三天、前一天各提醒一次"; font.pixelSize: 12; color: Theme.c.sub }

        Text {
            visible: add.error !== ""
            text: add.error
            font.pixelSize: 12
            font.bold: true
            color: Theme.c.red
            transform: Translate { id: errShift }
        }

        Item { Layout.fillHeight: true }

        // 出牌 · 儲存
        Item {
            Layout.fillWidth: true
            implicitHeight: 44
            rotation: -1
            Accessible.role: Accessible.Button
            Accessible.name: "儲存"
            Rectangle { x: 3; y: 3; width: parent.width; height: parent.height; radius: 6; color: Theme.c.btnShadow }
            Rectangle {
                anchors.fill: parent
                radius: 6
                color: Theme.c.btn
                Behavior on color { ColorAnimation { duration: 300 } }
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8
                    Suit { width: 16; height: 16; suit: "heart"; color: Theme.c.btnInk }
                    Text { text: "出牌 · 儲存"; font.pixelSize: 16; font.weight: Font.Black; font.letterSpacing: 2; color: Theme.c.btnInk }
                }
            }
            MouseArea { id: saveMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: add.save() }
            scale: saveMa.pressed ? 0.96 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
        }
    }

    SequentialAnimation {
        id: shakeErr
        NumberAnimation { target: errShift; property: "x"; to: -4; duration: 50 }
        NumberAnimation { target: errShift; property: "x"; to: 4; duration: 70 }
        NumberAnimation { target: errShift; property: "x"; to: 0; duration: 50 }
    }
}
