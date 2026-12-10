import QtQuick

// 打勾欄 = 愛心。點一下填滿並「噗」地彈一下
Item {
    id: root
    property bool checked: false
    property string label: ""
    property real size: 24
    signal clicked()
    implicitWidth: size + 8
    implicitHeight: size + 8
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: checked

    Suit {
        id: heart
        anchors.centerIn: parent
        width: root.size; height: root.size
        suit: "heart"
        color: root.checked ? Theme.c.red : (ma.containsMouse ? "#33C4283C" : "transparent")
        stroke: Theme.c.red
        strokeWidth: 1.8
        Behavior on color { ColorAnimation { duration: 150 } }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { pop.restart(); root.clicked() }
    }
    SequentialAnimation {
        id: pop
        NumberAnimation { target: heart; property: "scale"; to: 1.35; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: heart; property: "scale"; to: 1.0; duration: 200; easing.type: Easing.OutBack }
    }
}
