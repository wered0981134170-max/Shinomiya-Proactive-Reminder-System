import QtQuick

// 竹節分隔線
Row {
    id: root
    property int nodes: 2
    property color stem: Theme.c.bamboo
    property color node: Theme.c.bambooNode
    height: 8
    spacing: 0
    Repeater {
        model: root.nodes * 2 + 1
        Rectangle {
            readonly property bool isNode: index % 2 === 1
            width: isNode ? 3 : (root.width - root.nodes * 3) / (root.nodes + 1)
            height: isNode ? 8 : 2
            radius: isNode ? 1.5 : 0
            anchors.verticalCenter: parent.verticalCenter
            color: isNode ? root.node : root.stem
        }
    }
}
