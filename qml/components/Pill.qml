import QtQuick
import QtQuick.Layouts

// 可選取的小牌（分頁、等級、快速日期）。選中時變成一張歪著的牌。
Item {
    id: root
    property string text: ""
    property bool checked: false
    property string suit: ""             // 空字串 = 不顯示花色
    property color suitColor: Theme.c.red
    property bool small: false
    property real tiltOn: -2
    signal clicked()

    implicitHeight: small ? 26 : 32
    implicitWidth: row.implicitWidth + (small ? 16 : 22)
    Accessible.role: Accessible.Button
    Accessible.name: root.text
    Accessible.checked: root.checked

    Rectangle {          // 沒選中：細框
        anchors.fill: parent
        radius: small ? height / 2 : 5
        color: ma.containsMouse && !root.checked ? (Theme.c.dark ? "#22F5F0E6" : "#33FFFFFF") : "transparent"
        border.color: Theme.c.line
        opacity: root.checked ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }
    CardBase {           // 選中：一張牌
        anchors.fill: parent
        radius: 5
        dx: 2; dy: 2
        opacity: root.checked ? 1 : 0
        rotation: root.checked ? root.tiltOn : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
    }
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5
        rotation: root.checked ? root.tiltOn : 0
        Suit {
            visible: root.suit !== ""
            width: 11; height: 11
            suit: root.suit || "heart"
            color: root.suitColor
        }
        Text {
            text: root.text
            font.pixelSize: root.small ? 11 : 12
            font.bold: true
            color: root.checked ? Theme.c.cardInk : Theme.c.sub
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    scale: ma.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
}
