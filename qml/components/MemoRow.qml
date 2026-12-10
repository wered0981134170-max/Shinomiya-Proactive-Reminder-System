import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// 備忘錄頁的一列：備忘錄（紅黃藍）與行事曆（粉白）共用
//   滑過「特殊日程」→ 害羞：泛起櫻色紅暈、輕輕抖兩下
Item {
    id: row
    property int itemId: -1
    property string kind: "memo"
    property string title: ""
    property string level: "normal"
    property string tag: ""
    property string whenText: ""
    property bool hasCheck: false
    readonly property bool special: kind === "cal" && level === "special"

    implicitHeight: 40

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.c.cardRadius
        color: Theme.c.card
        border.width: 1
        border.color: hover.hovered ? (row.special ? Theme.c.sakura : Theme.c.line) : "transparent"
        Behavior on color { ColorAnimation { duration: 300 } }
        transform: Translate { id: shake; x: 0 }

        // 紅暈
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: row.special && hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260 } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(0.91, 0.63, 0.69, 0.40) }
                GradientStop { position: 0.6; color: Qt.rgba(0.96, 0.76, 0.80, 0.10) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10
            LevelTag { level: row.level; text: row.tag }
            Text {
                Layout.fillWidth: true
                text: row.title
                elide: Text.ElideRight
                font.pixelSize: 14
                color: Theme.c.ink
            }
            Text { text: row.whenText; font.pixelSize: 11; color: Theme.c.sub }
            Rectangle {
                visible: row.kind === "memo" && row.hasCheck
                implicitWidth: 18
                implicitHeight: 18
                radius: Theme.c.mode === "cute" ? 9 : 3
                color: checkMa.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                border.color: Theme.c[row.level] || Theme.c.normal
                border.width: 2
                Accessible.role: Accessible.CheckBox
                Accessible.name: "完成 " + row.title
                MouseArea {
                    id: checkMa
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: doneAnim.start()
                }
            }
        }
    }

    HoverHandler {
        id: hover
        onHoveredChanged: if (hovered && row.special) shy.restart()
    }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: menu.popup() }
    Menu {
        id: menu
        MenuItem { text: "完成（命中）"; visible: row.kind === "memo"; height: visible ? implicitHeight : 0; onTriggered: doneAnim.start() }
        MenuItem { text: "刪除"; onTriggered: Backend.deleteItem(row.itemId) }
    }

    SequentialAnimation {
        id: shy
        NumberAnimation { target: shake; property: "x"; to: -2; duration: 50 }
        NumberAnimation { target: shake; property: "x"; to: 2; duration: 70 }
        NumberAnimation { target: shake; property: "x"; to: -1.5; duration: 70 }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: 60 }
    }
    SequentialAnimation {
        id: doneAnim
        NumberAnimation { target: bg; property: "opacity"; to: 0.35; duration: 180 }
        ScriptAction { script: Backend.complete(row.itemId) }
    }
}
