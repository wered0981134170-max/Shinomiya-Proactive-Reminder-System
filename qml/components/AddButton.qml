import QtQuick

// ＋ 新增（像一張往右歪的紅牌）
Item {
    id: root
    property string text: "＋ 新增"
    signal clicked()
    implicitWidth: label.implicitWidth + 22
    implicitHeight: 28
    rotation: 3
    Accessible.role: Accessible.Button
    Accessible.name: "新增一則"

    Rectangle { x: 2; y: 2; width: parent.width; height: parent.height; radius: 4; color: Theme.c.btnShadow }
    Rectangle {
        anchors.fill: parent
        radius: 4
        color: Theme.c.btn
        Behavior on color { ColorAnimation { duration: 300 } }
        Text { id: label; anchors.centerIn: parent; text: root.text; font.pixelSize: 12; font.bold: true; color: Theme.c.btnInk }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    scale: ma.pressed ? 0.92 : (ma.containsMouse ? 1.05 : 1)
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
}
