import QtQuick
import QtQuick.Layouts
import "../components"

// 行事曆：月曆是一張黑紅（或粉白）棋盤。點日期 → 那一格像被抽出來的牌翹起來。
// 雙擊日期直接新增日程。
Item {
    id: page
    signal addOn(string dateText)

    property int year: Backend.stats.year
    property int month: Backend.stats.month
    property int selY: Backend.stats.year
    property int selM: Backend.stats.month
    property int selD: Backend.stats.day
    property int rev: 0                    // 資料更新時 +1，讓下面兩個綁定重新計算（不能直接賦值，會把綁定拆掉）
    property var cells: { rev; return Backend.monthCells(year, month) }
    property var events: { rev; return Backend.eventsOn(selY, selM, selD) }
    readonly property var monthEn: ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
    readonly property var monthZh: ["一月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "十一月", "十二月"]
    readonly property int rows: cells.slice(35).some(function (c) { return c.inMonth }) ? 6 : 5

    Connections {
        target: Backend
        function onDataRefreshed() { page.rev++ }
    }

    function shift(delta) {
        slide.dir = delta
        slide.restart()
    }

    component MonthButton: Item {
        id: mb
        property string label
        property string tip
        property real tilt: 0
        signal clicked()
        implicitWidth: 32
        implicitHeight: 32
        rotation: tilt
        Accessible.role: Accessible.Button
        Accessible.name: tip
        CardBase {
            anchors.fill: parent
            radius: 5
            Text { anchors.centerIn: parent; text: mb.label; font.family: Theme.c.display; font.weight: Font.Black; font.pixelSize: 18; color: Theme.c.cardInk }
        }
        MouseArea { id: ma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mb.clicked() }
        scale: ma.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 10

        PageHeader { Layout.fillWidth: true; eyebrow: "CALENDAR · 月の盤面"; title: "行事曆" }

        RowLayout {
            Layout.fillWidth: true
            MonthButton { label: "‹"; tip: "上個月"; tilt: -5; onClicked: page.shift(-1) }
            Item { Layout.fillWidth: true }
            Text { text: page.monthEn[page.month - 1] + " " + page.year; font.family: Theme.c.display; font.weight: Font.Black; font.pixelSize: 22; color: Theme.c.ink }
            Text { text: page.monthZh[page.month - 1]; font.pixelSize: 12; color: Theme.c.sub }
            Item { Layout.fillWidth: true }
            MonthButton { label: "›"; tip: "下個月"; tilt: 5; onClicked: page.shift(1) }
        }

        // 棋盤
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: board.implicitHeight + 16
            radius: 10
            color: Theme.c.panel
            border.color: Theme.c.line
            ColumnLayout {
                id: board
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6
                Row {
                    Layout.fillWidth: true
                    Repeater {
                        model: ["日", "一", "二", "三", "四", "五", "六"]
                        Text {
                            width: board.width / 7
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            font.pixelSize: 11
                            font.bold: true
                            color: index === 0 ? Theme.c.red : index === 6 ? Theme.c.accent : Theme.c.sub
                        }
                    }
                }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: grid.height
                Grid {
                    id: grid
                    columns: 7
                    Repeater {
                        model: page.cells.slice(0, page.rows * 7)
                        delegate: Item {
                            id: cell
                            required property var modelData
                            required property int index
                            readonly property bool picked: modelData.y === page.selY && modelData.m === page.selM && modelData.d === page.selD
                            width: board.width / 7
                            height: 40
                            z: picked ? 2 : 0
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData.m + "月" + modelData.d + "日" + (modelData.special ? "，特殊日程" : modelData.plain ? "，有日程" : "")

                            Rectangle {      // 棋盤格
                                anchors.fill: parent
                                color: (Math.floor(cell.index / 7) + cell.index % 7) % 2 ? Theme.c.checkA : Theme.c.checkB
                            }
                            CardBase {       // 被抽出來的那一格
                                anchors.fill: parent
                                radius: 5
                                visible: cell.picked
                                rotation: -5
                                scale: cell.picked ? 1.08 : 0.6
                                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                            }
                            Column {
                                anchors.centerIn: parent
                                rotation: cell.picked ? -5 : 0
                                spacing: 1
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 24; height: 24; radius: 12
                                    color: cell.modelData.isToday ? Theme.c.red : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: cell.modelData.d
                                        font.pixelSize: 13
                                        font.bold: true
                                        opacity: cell.modelData.inMonth ? 1 : 0.45
                                        color: cell.modelData.isToday ? "#FFFFFF"
                                             : cell.picked ? Theme.c.cardInk
                                             : cell.modelData.sunday ? Theme.c.red : Theme.c.ink
                                    }
                                }
                                Suit {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 10; height: 10
                                    visible: cell.modelData.plain || cell.modelData.special
                                    suit: cell.modelData.special ? "heart" : "club"
                                    color: cell.modelData.special ? "#F27C95" : (cell.picked ? Theme.c.cardInk : Theme.c.ink)
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    page.selY = cell.modelData.y; page.selM = cell.modelData.m; page.selD = cell.modelData.d
                                    if (!cell.modelData.inMonth) { page.year = cell.modelData.y; page.month = cell.modelData.m }
                                }
                                onDoubleClicked: page.addOn(Backend.dateText(cell.modelData.y, cell.modelData.m, cell.modelData.d))
                            }
                        }
                    }
                }
                }
            }
        }

        RowLayout {
            spacing: 12
            RowLayout { spacing: 4; Suit { width: 11; height: 11; suit: "club"; color: Theme.c.ink } Text { text: "日程提醒"; font.pixelSize: 11; color: Theme.c.sub } }
            RowLayout { spacing: 4; Suit { width: 11; height: 11; suit: "heart"; color: "#F27C95" } Text { text: "特殊日程"; font.pixelSize: 11; color: Theme.c.sub } }
            RowLayout { spacing: 4; Rectangle { width: 10; height: 10; radius: 5; color: Theme.c.red } Text { text: "今天"; font.pixelSize: 11; color: Theme.c.sub } }
            Item { Layout.fillWidth: true }
            Text { text: "雙擊日期可新增"; font.pixelSize: 11; color: Theme.c.sub }
        }

        Text {
            text: page.selM + " 月 " + page.selD + " 日"
            font.family: Theme.c.serif
            font.weight: Font.Black
            font.pixelSize: 14
            color: Theme.c.ink
        }
        Repeater {
            model: page.events
            PlayingCard {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.rightMargin: 6
                compact: true
                kind: "cal"
                itemId: modelData.id
                title: modelData.title
                meta: modelData.name + " · " + modelData.time + " · 前一週、前三天、前一天提醒"
                rank: modelData.rank
                suit: modelData.suit
                level: modelData.level
                hasCheck: false
                tilt: index % 2 ? 1 : -1
            }
        }
        Text {
            visible: page.events.length === 0
            text: "這天沒有日程。"
            font.pixelSize: 12
            color: Theme.c.sub
        }
        Item { Layout.fillHeight: true }
    }

    // 換月：棋盤往左 / 右滑出再滑入
    SequentialAnimation {
        id: slide
        property int dir: 1
        ParallelAnimation {
            NumberAnimation { target: grid; property: "opacity"; to: 0; duration: 110 }
            NumberAnimation { target: grid; property: "x"; to: -24 * slide.dir; duration: 110; easing.type: Easing.InCubic }
        }
        ScriptAction {
            script: {
                var m = page.month + slide.dir, y = page.year
                if (m < 1) { m = 12; y -= 1 }
                if (m > 12) { m = 1; y += 1 }
                page.year = y; page.month = m
                grid.x = 24 * slide.dir
            }
        }
        ParallelAnimation {
            NumberAnimation { target: grid; property: "opacity"; to: 1; duration: 160 }
            NumberAnimation { target: grid; property: "x"; to: 0; duration: 160; easing.type: Easing.OutCubic }
        }
    }
}
