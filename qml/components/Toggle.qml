import QtQuick

// 開關：圓鈕是一顆白色愛心
Item {
    id: root
    property bool checked: false
    property string label: ""
    signal toggled(bool value)
    implicitWidth: 44
    implicitHeight: 24
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.checked: root.checked

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.c.red : "#59808080"
        Behavior on color { ColorAnimation { duration: 200 } }
        Suit {
            width: 16; height: 16
            y: 4
            x: root.checked ? parent.width - width - 4 : 4
            suit: "heart"
            color: root.checked ? "#FFFFFF" : Theme.c.ivory
            Behavior on x { NumberAnimation { duration: 240; easing.type: Theme.c.bounce ? Easing.OutBack : Easing.OutCubic } }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
