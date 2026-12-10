import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../components"

// 本日の勝敗：未完成的備忘錄 = 手上這一手牌
//   新增時：牌從右邊「發」進來
//   完成時：愛心填滿、牌滑出去；上面的愛心進度多亮一顆
Item {
    id: page
    signal addRequested()

    readonly property int total: Backend.stats.total || 0
    readonly property int won: Backend.stats.doneToday || 0
    readonly property var tilts: [-1.6, 1.2, -0.6, 1.5, -1.2, 0.8, -1.0, 1.3]

    component SuitChip: Rectangle {
        id: chip
        property string suit
        property color suitColor
        property string label
        property int n: 0
        property bool hideWhenZero: false
        visible: !(hideWhenZero && n === 0)
        implicitWidth: chipRow.implicitWidth + 14
        implicitHeight: 22
        radius: Theme.c.dark ? 3 : 11
        color: Theme.c.dark ? Theme.c.ivory : "#FFFFFF"
        RowLayout {
            id: chipRow
            anchors.centerIn: parent
            spacing: 4
            Suit { width: 10; height: 10; suit: chip.suit; color: chip.suitColor }
            Text { text: chip.label + " " + chip.n; font.pixelSize: 11; font.bold: true; color: chip.suitColor }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 10

        PageHeader {
            Layout.fillWidth: true
            eyebrow: "ROUND " + (Backend.stats.dateEn || "")
            title: "本日の勝敗"
            titleSize: 34
        }

        // 愛心進度：命中幾件就亮幾顆
        RowLayout {
            spacing: 4
            Repeater {
                model: 10                       // 固定 10 顆，用 visible 控制（避免重建圖形）
                Suit {
                    visible: index < Math.min(Math.max(page.total, 1), 10)
                    width: 20; height: 20
                    suit: "heart"
                    color: index < page.won ? Theme.c.red : (Theme.c.dark ? "transparent" : "#99FFFFFF")
                    stroke: Theme.c.red
                    strokeWidth: 1.6
                    scale: index < page.won ? 1 : 0.92
                    Behavior on color { ColorAnimation { duration: 300 } }
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                }
            }
            Text {
                Layout.leftMargin: 6
                text: page.won + " / " + page.total
                font.family: Theme.c.display
                font.weight: Font.Black
                font.pixelSize: 15
                color: Theme.c.accent
            }
            Text { text: "命中"; font.pixelSize: 11; color: Theme.c.sub }
        }

        RowLayout {
            spacing: 6
            SuitChip { suit: "heart"; suitColor: Theme.c.suit_overdue; label: "逾期"; n: Backend.stats.overdue || 0; hideWhenZero: true }
            SuitChip { suit: "heart"; suitColor: Theme.c.suit_limit; label: "限時"; n: Backend.stats.limit || 0 }
            SuitChip { suit: "diamond"; suitColor: Theme.c.suit_urgent; label: "急件"; n: Backend.stats.urgent || 0 }
            SuitChip { suit: "spade"; suitColor: Theme.c.suit_normal; label: "普通"; n: Backend.stats.normal || 0 }
            Item { Layout.fillWidth: true }
            AddButton { onClicked: page.addRequested() }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 2
            clip: true
            spacing: 8
            topMargin: 4
            bottomMargin: 12
            leftMargin: 4
            rightMargin: 6
            model: Backend.todayModel
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

            delegate: PlayingCard {
                required property var model
                required property int index
                width: ListView.view.width - 10
                itemId: model.id
                kind: model.kind
                title: model.title
                meta: model.dueText
                rank: model.rank
                suit: model.suit
                level: model.level
                hasCheck: model.hasCheck
                tilt: page.tilts[Math.max(index, 0) % page.tilts.length]
            }

            // 發牌：從右邊飛進來
            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "x"; from: 260; duration: 380; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
                    NumberAnimation { property: "scale"; from: 0.85; to: 1; duration: 380; easing.type: Easing.OutBack }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: 220 }
                    NumberAnimation { property: "x"; to: 60; duration: 220; easing.type: Easing.InCubic }
                }
            }
            displaced: Transition {
                NumberAnimation { properties: "x,y"; duration: 280; easing.type: Easing.OutBack }
            }
        }
    }

    // 全部完成：三張牌背攤開 + 「本日作戰，勝利。」
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 70
        spacing: 18
        visible: list.count === 0
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Item {
            width: 130; height: 96
            anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: 3
                Rectangle {
                    x: 32 + (index - 1) * 30; y: 6
                    width: 60; height: 84; radius: 6
                    color: Theme.c.ivory
                    rotation: (index - 1) * 16
                    transformOrigin: Item.Bottom
                    Checker { anchors.fill: parent; anchors.margins: 4; cell: 9 }
                    SequentialAnimation on rotation {
                        loops: Animation.Infinite
                        running: list.count === 0
                        NumberAnimation { to: (index - 1) * 20; duration: 1400; easing.type: Easing.InOutSine }
                        NumberAnimation { to: (index - 1) * 16; duration: 1400; easing.type: Easing.InOutSine }
                    }
                }
            }
            Suit { anchors.horizontalCenter: parent.horizontalCenter; y: 30; width: 34; height: 34; suit: "heart"; color: Theme.c.red }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "本日作戰，勝利。"
            font.family: Theme.c.serif
            font.weight: Font.Black
            font.pixelSize: 20
            color: Theme.c.ink
        }
    }
}
