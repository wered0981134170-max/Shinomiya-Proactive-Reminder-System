import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../components"

// 備忘錄：備忘錄（A♥ K♦ Q♠）和行事曆（點數 = 日期，♣ / ♥）依日期混成一手牌
Item {
    id: page
    signal addRequested()
    readonly property var tilts: [-1.2, 0.9, -0.5, 1.1, -1.0, 0.6, -0.8, 1.0]

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 10

        PageHeader { Layout.fillWidth: true; eyebrow: "ALL CARDS · 手札"; title: "備忘錄" }

        RowLayout {
            spacing: 8
            Repeater {
                model: [{ k: "all", t: "全部" }, { k: "memo", t: "備忘錄" }, { k: "cal", t: "行事曆" }]
                Pill {
                    required property var modelData
                    required property int index
                    text: modelData.t
                    checked: Backend.memoFilter === modelData.k
                    tiltOn: index % 2 ? 3 : -3
                    onClicked: Backend.memoFilter = modelData.k
                }
            }
            Item { Layout.fillWidth: true }
            AddButton { onClicked: page.addRequested() }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            topMargin: 4
            bottomMargin: 12
            leftMargin: 4
            rightMargin: 6
            model: Backend.memoModel
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }
            delegate: PlayingCard {
                required property var model
                required property int index
                width: ListView.view.width - 10
                compact: true
                itemId: model.id
                kind: model.kind
                title: model.title
                meta: model.kind === "cal" ? model.dueText + " · 前 7／3／1 天提醒" : model.tag
                when: model.whenText
                rank: model.rank
                suit: model.suit
                level: model.level
                hasCheck: model.hasCheck
                tilt: page.tilts[Math.max(index, 0) % page.tilts.length]
            }
            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 }
                    NumberAnimation { property: "x"; from: 120; duration: 300; easing.type: Easing.OutCubic }
                }
            }
            remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 180 } }
            displaced: Transition { NumberAnimation { properties: "y"; duration: 240; easing.type: Easing.OutCubic } }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: list.count === 0
        text: "手上沒有牌，按「＋ 新增」抽一張吧"
        font.pixelSize: 13
        color: Theme.c.sub
    }
}
