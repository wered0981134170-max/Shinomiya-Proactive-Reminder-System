import QtQuick

// 一張牌的底：冰輝夜用「硬陰影」（往右下錯開的實色塊），小輝夜用「柔和陰影」
Item {
    id: root
    default property alias content: face.data
    property color color: Theme.c.card
    property real radius: 7
    property bool hard: Theme.c.hardShadow
    property color shadowColor: Theme.c.shadow
    property real dx: 3
    property real dy: 4
    property alias borderColor: face.border.color
    property alias borderWidth: face.border.width

    Rectangle {
        visible: root.hard
        x: root.dx; y: root.dy
        width: root.width; height: root.height
        radius: root.radius
        color: root.shadowColor
    }
    Rectangle {
        visible: !root.hard
        x: -2; y: 6
        width: root.width + 4; height: root.height + 1
        radius: root.radius + 3
        color: root.shadowColor
        opacity: 0.45
    }
    Rectangle {
        visible: !root.hard
        x: 0; y: 2
        width: root.width; height: root.height
        radius: root.radius
        color: root.shadowColor
        opacity: 0.55
    }
    Rectangle {
        id: face
        anchors.fill: parent
        radius: root.radius
        color: root.color
        border.width: 0
        border.color: "transparent"
        Behavior on color { ColorAnimation { duration: 300 } }
    }
}
