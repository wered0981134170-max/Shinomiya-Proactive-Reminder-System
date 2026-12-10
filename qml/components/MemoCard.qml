import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// 本日の勝敗 的卡片
//   打勾 → 一支箭從右邊飛進靶心 → 命中
//   右鍵刪除 → 摺扇「啪」地收起
//   逾期 → 蓋上「敗北」朱印
Item {
    id: card
    property int itemId: -1
    property string title: ""
    property string level: "normal"
    property string dueText: ""
    property bool hasCheck: true
    property bool busy: false

    implicitHeight: 58
    transformOrigin: Item.Bottom

    function hit() {
        if (busy) return
        busy = true
        hitAnim.start()
    }
    function fold() {
        if (busy) return
        busy = true
        foldAnim.start()
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.c.cardRadius
        color: Theme.c[card.level + "Bg"]
        border.width: 1
        border.color: hover.hovered ? Theme.c[card.level] : Theme.c[card.level + "Line"]
        Behavior on color { ColorAnimation { duration: 300 } }
        Behavior on border.color { ColorAnimation { duration: Theme.c.anim } }
        transform: Scale { id: fan; origin.x: 0; origin.y: bg.height / 2; xScale: 1 }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 12

            // 打勾欄 = 靶
            Item {
                id: box
                visible: card.hasCheck
                implicitWidth: 22
                implicitHeight: 22
                Accessible.role: Accessible.CheckBox
                Accessible.name: "完成 " + card.title
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.c.mode === "cute" ? 11 : 4
                    color: boxMa.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                    border.color: Theme.c[card.level]
                    border.width: 2
                }
                Icon {
                    id: rings
                    anchors.centerIn: parent
                    width: 22; height: 22
                    name: "target"
                    color: Theme.c[card.level + "Meta"]
                    opacity: 0
                    scale: 0.4
                }
                MouseArea {
                    id: boxMa
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.hit()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: card.title
                    elide: Text.ElideRight
                    font.pixelSize: 14
                    color: Theme.c.ink
                }
                Text {
                    Layout.fillWidth: true
                    text: card.dueText
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    color: Theme.c[card.level + "Meta"]
                }
            }

            // 逾期印章
            Rectangle {
                visible: card.level === "overdue"
                implicitWidth: 40
                implicitHeight: 24
                rotation: -12
                radius: 3
                color: "transparent"
                border.color: "#E0485C"
                border.width: 2
                Text { anchors.centerIn: parent; text: "敗北"; color: "#E0485C"; font.family: Theme.c.serif; font.bold: true; font.pixelSize: 12 }
                scale: visible ? 1 : 2
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
            }
        }

        // 飛來的箭
        Icon {
            id: arrow
            visible: false
            width: 30; height: 30
            y: (bg.height - height) / 2
            name: "arrowFly"
            stroke: 1.8
            color: Theme.c.gold
        }
    }

    HoverHandler { id: hover }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: menu.popup()
    }
    Menu {
        id: menu
        MenuItem { text: "完成（命中）"; onTriggered: card.hit() }
        MenuItem { text: "刪除"; onTriggered: card.fold() }
    }

    SequentialAnimation {
        id: hitAnim
        ScriptAction { script: { arrow.x = bg.width; arrow.visible = true } }
        NumberAnimation { target: arrow; property: "x"; to: 8; duration: 280; easing.type: Easing.InQuad }
        ScriptAction { script: arrow.visible = false }
        ParallelAnimation {
            NumberAnimation { target: rings; property: "opacity"; to: 1; duration: 120 }
            NumberAnimation { target: rings; property: "scale"; to: 1.3; duration: 220; easing.type: Easing.OutBack }
        }
        PauseAnimation { duration: 180 }
        ScriptAction { script: Backend.complete(card.itemId) }
    }

    SequentialAnimation {
        id: foldAnim
        ParallelAnimation {
            NumberAnimation { target: fan; property: "xScale"; to: 0.03; duration: 240; easing.type: Easing.InCubic }
            NumberAnimation { target: bg; property: "opacity"; to: 0.3; duration: 240 }
        }
        ScriptAction { script: Backend.deleteItem(card.itemId) }
    }
}
