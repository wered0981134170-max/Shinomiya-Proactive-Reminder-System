import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// 一則備忘錄 / 日程 = 一張撲克牌
//   點愛心完成 → 愛心填滿、牌滑出去變淡 → 移到「備忘錄の敗北」
//   右鍵刪除   → 牌翻面（看到棋盤牌背）後消失
//   滑過       → 牌被拿起來一點；特殊日程會害羞（泛紅、抖兩下）
//   逾期       → 蓋上「敗北」印章
Item {
    id: card
    property int itemId: -1
    property string kind: "memo"
    property string title: ""
    property string meta: ""
    property string when: ""
    property string rank: "Q"
    property string suit: "spade"
    property string level: "normal"
    property bool hasCheck: true
    property real tilt: 0
    property bool compact: false
    property bool busy: false
    readonly property bool special: kind === "cal" && level === "special"
    readonly property color ink: Theme.c["suit_" + level] || Theme.c.suit_normal

    implicitHeight: compact ? 46 : 56
    rotation: hover.hovered && !busy ? tilt * 0.3 : tilt
    Behavior on rotation { NumberAnimation { duration: 160 } }

    function hit() {
        if (busy) return
        busy = true
        hitAnim.start()
    }
    function flipAway() {
        if (busy) return
        busy = true
        flipAnim.start()
    }

    transform: [
        Translate { id: slide; y: hover.hovered && !card.busy ? -2 : 0; Behavior on y { NumberAnimation { duration: 140 } } },
        Translate { id: shake; x: 0 },
        Rotation { id: flip; origin.x: card.width / 2; origin.y: card.height / 2; axis { x: 0; y: 1; z: 0 } angle: 0 }
    ]

    CardBase {
        id: base
        anchors.fill: parent
        color: card.special ? Theme.c.specialCard : Theme.c.card

        // 害羞紅暈
        Rectangle {
            anchors.fill: parent
            radius: 7
            opacity: card.special && hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#66E8A0B0" }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 8
            spacing: 10

            // 左上角的點數與花色
            ColumnLayout {
                Layout.preferredWidth: 30
                spacing: 0
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: card.rank
                    font.family: Theme.c.display
                    font.weight: Font.Black
                    font.pixelSize: card.compact ? 17 : 19
                    color: card.ink
                }
                Suit {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: card.compact ? 14 : 16
                    Layout.preferredHeight: card.compact ? 14 : 16
                    suit: card.suit
                    color: card.ink
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: card.title
                    elide: Text.ElideRight
                    font.pixelSize: 14
                    font.bold: true
                    color: Theme.c.cardInk
                }
                Text {
                    Layout.fillWidth: true
                    text: card.meta
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    color: card.ink
                }
            }
            Text {
                visible: card.when !== ""
                text: card.when
                font.pixelSize: 11
                font.bold: true
                color: Theme.c.cardMuted
            }
            // 逾期印章
            Rectangle {
                visible: card.level === "overdue"
                implicitWidth: 40; implicitHeight: 22
                rotation: -12
                radius: 3
                color: "transparent"
                border.color: Theme.c.stamp
                border.width: 2
                Text { anchors.centerIn: parent; text: "敗北"; font.family: Theme.c.serif; font.weight: Font.Black; font.pixelSize: 12; color: Theme.c.stamp }
            }
            HeartCheck {
                id: heartBox
                visible: card.kind === "memo" && card.hasCheck
                size: card.compact ? 20 : 24
                label: "完成 " + card.title
                onClicked: card.hit()
            }
        }

        // 特殊日程的條紋膠帶
        Ribbon {
            visible: card.special
            width: 34; height: 9
            x: parent.width - 26; y: 2
            rotation: 35
            shadow: false
            stripes: [["#F27C95", 6], ["#FFFFFF", 2]]
        }
    }

    // 翻面時看到的牌背
    Rectangle {
        id: back
        anchors.fill: parent
        radius: 7
        visible: flip.angle > 90
        color: Theme.c.ivory
        Checker { anchors.fill: parent; anchors.margins: 3; cell: 8 }
    }

    HoverHandler { id: hover; onHoveredChanged: if (hovered && card.special) shy.restart() }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: menu.popup() }
    Menu {
        id: menu
        MenuItem { text: "完成（命中）"; enabled: card.kind === "memo"; onTriggered: card.hit() }
        MenuItem { text: "刪除（翻牌）"; onTriggered: card.flipAway() }
    }

    SequentialAnimation {
        id: shy
        NumberAnimation { target: shake; property: "x"; to: -2; duration: 50 }
        NumberAnimation { target: shake; property: "x"; to: 2; duration: 70 }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: 60 }
    }
    SequentialAnimation {
        id: hitAnim
        ScriptAction { script: heartBox.checked = true }
        PauseAnimation { duration: 180 }
        ParallelAnimation {
            NumberAnimation { target: base; property: "x"; to: 18; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { target: base; property: "opacity"; to: 0.5; duration: 220 }
        }
        ScriptAction { script: Backend.complete(card.itemId) }
    }
    SequentialAnimation {
        id: flipAnim
        NumberAnimation { target: flip; property: "angle"; to: 180; duration: 360; easing.type: Easing.InOutCubic }
        PauseAnimation { duration: 120 }
        ScriptAction { script: Backend.deleteItem(card.itemId) }
    }
}
