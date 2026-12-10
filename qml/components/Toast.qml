import QtQuick
import QtQuick.Layouts

// 底部的「復原」提示：一張從下面滑上來的牌，5 秒後收起
Item {
    id: toast
    property string action: ""
    property int itemId: -1
    property alias message: label.text

    function show(msg, act, id) {
        message = msg
        action = act
        itemId = id
        hideTimer.restart()
        state = "shown"
    }

    width: parent ? parent.width - 32 : 300
    height: 40
    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
    y: parent ? parent.height + 10 : 0
    rotation: -1.5
    opacity: 0
    state: "hidden"
    states: [
        State { name: "shown"; PropertyChanges { toast.y: toast.parent.height - toast.height - 16; toast.opacity: 1 } }
    ]
    transitions: Transition {
        NumberAnimation { properties: "y,opacity"; duration: 260; easing.type: Easing.OutBack }
    }

    Timer { id: hideTimer; interval: 5000; onTriggered: toast.state = "hidden" }

    CardBase {
        anchors.fill: parent
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            spacing: 8
            Suit { width: 14; height: 14; suit: toast.action === "delete" ? "spade" : "heart"; color: Theme.c.red }
            Text {
                id: label
                Layout.fillWidth: true
                elide: Text.ElideRight
                color: Theme.c.cardInk
                font.pixelSize: 13
            }
            Rectangle {
                implicitWidth: 52
                implicitHeight: 28
                radius: 4
                color: Theme.c.red
                Accessible.role: Accessible.Button
                Accessible.name: "復原"
                Text { anchors.centerIn: parent; text: "復原"; color: "#FFFFFF"; font.bold: true; font.pixelSize: 13 }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Backend.undo(toast.action, toast.itemId)
                        toast.state = "hidden"
                    }
                }
            }
        }
    }
}
