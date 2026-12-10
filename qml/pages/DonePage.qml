import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../components"

// 備忘錄の敗北：被你擊敗的備忘錄 = 打出去的牌（捨て札）
Item {
    id: page
    readonly property var tilts: [-0.8, 0.7, -0.5, 0.9, -0.7, 0.6, -0.9]

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 10

        PageHeader { Layout.fillWidth: true; eyebrow: "DISCARD PILE · 捨て札"; title: "備忘錄の敗北" }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 64
            radius: 10
            color: Theme.c.panel
            border.color: Theme.c.line
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 16
                spacing: 14
                Text {
                    text: Backend.stats.doneMonth || 0
                    font.family: Theme.c.display
                    font.weight: Font.Black
                    font.pixelSize: 42
                    color: Theme.c.red
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { text: "本月 · 勝"; font.family: Theme.c.serif; font.weight: Font.Black; font.pixelSize: 16; color: Theme.c.ink }
                    Text { text: "被你擊敗的備忘錄"; font.pixelSize: 11; color: Theme.c.sub }
                }
                Item {       // 三張攤開的牌背
                    implicitWidth: 54
                    implicitHeight: 40
                    Repeater {
                        model: 3
                        Rectangle {
                            x: index * 12; y: 2
                            width: 24; height: 34; radius: 3
                            color: Theme.c.ivory
                            rotation: (index - 1) * 14
                            Checker { anchors.fill: parent; anchors.margins: 2; cell: 4 }
                        }
                    }
                }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 5
            topMargin: 2
            bottomMargin: 12
            leftMargin: 4
            rightMargin: 6
            model: Backend.doneModel
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 5 }

            // 分組標題 = 一小段剪了尾巴的彩帶
            section.property: "group"
            section.delegate: Item {
                required property string section
                width: ListView.view.width
                height: 30
                Item {
                    y: 8
                    width: tagText.implicitWidth + 26
                    height: 18
                    clip: true
                    Ribbon { anchors.fill: parent; shadow: false; stripes: [["#F6A3B4", 10], ["#F9C9D3", 3]] }
                    Text { id: tagText; x: 8; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.section; font.pixelSize: 11; font.weight: Font.Black; font.letterSpacing: 2; color: "#5A0F1A" }
                    Rectangle { x: parent.width - 6; y: 3; width: 12; height: 12; rotation: 45; color: Theme.c.dark ? "#1A0D12" : "#F2AEB7" }
                }
            }

            delegate: Item {
                id: row
                required property var model
                required property int index
                width: ListView.view.width - 10
                height: 38
                rotation: page.tilts[Math.max(index, 0) % page.tilts.length]
                CardBase {
                    anchors.fill: parent
                    radius: 6
                    opacity: 0.9
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 8
                        ColumnLayout {
                            Layout.preferredWidth: 26
                            spacing: 0
                            opacity: 0.6
                            Text { Layout.alignment: Qt.AlignHCenter; text: row.model.rank; font.family: Theme.c.display; font.weight: Font.Black; font.pixelSize: 15; color: Theme.c["suit_" + row.model.level] }
                            Suit { Layout.alignment: Qt.AlignHCenter; width: 11; height: 11; suit: row.model.suit; color: Theme.c["suit_" + row.model.level] }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.model.title
                            font.pixelSize: 13
                            font.strikeout: true
                            elide: Text.ElideRight
                            color: Theme.c.cardMuted
                        }
                        Rectangle {          // 命中印章
                            implicitWidth: 38; implicitHeight: 20
                            radius: 4
                            rotation: -10
                            color: "transparent"
                            border.color: Theme.c.stamp
                            border.width: 2
                            Text { anchors.centerIn: parent; text: "命中"; font.family: Theme.c.serif; font.weight: Font.Black; font.pixelSize: 11; color: Theme.c.stamp }
                        }
                        Text { text: row.model.doneTime; font.pixelSize: 11; color: Theme.c.cardMuted }
                        Rectangle {
                            implicitWidth: 40; implicitHeight: 24
                            radius: 4
                            color: undoMa.containsMouse ? "#22000000" : "transparent"
                            border.color: "#C9B9BC"
                            Accessible.role: Accessible.Button
                            Accessible.name: "復原 " + row.model.title
                            Text { anchors.centerIn: parent; text: "復原"; font.pixelSize: 11; color: Theme.c.cardMuted }
                            MouseArea { id: undoMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Backend.uncomplete(row.model.id) }
                        }
                    }
                }
            }
            add: Transition { NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 260 } }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: 220 }
                    NumberAnimation { property: "x"; to: -60; duration: 220 }
                }
            }
            displaced: Transition { NumberAnimation { properties: "y"; duration: 220 } }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: list.count === 0
        text: "還沒有擊敗任何備忘錄"
        font.pixelSize: 13
        color: Theme.c.sub
    }
}
