import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// 便利貼頂端：拖曳區 + 置頂 / 縮小 / 關閉（關閉 = 縮到系統匣）
Item {
    id: bar
    implicitHeight: 28

    DragHandler {
        target: null
        onActiveChanged: if (active) bar.Window.window.startSystemMove()
    }

    component BarButton: Rectangle {
        id: bb
        property string icon
        property color tint: Theme.c.faint
        property string tip
        signal clicked()
        implicitWidth: 26
        implicitHeight: 24
        radius: 4
        color: ma.containsMouse ? (Theme.c.dark ? "#33F5F0E6" : "#408C1C2B") : "transparent"
        Accessible.role: Accessible.Button
        Accessible.name: tip
        Icon { anchors.centerIn: parent; width: 12; height: 12; stroke: 2; name: bb.icon; color: bb.tint }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            onClicked: bb.clicked()
            ToolTip.visible: containsMouse
            ToolTip.delay: 600
            ToolTip.text: bb.tip
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 6
        spacing: 2
        Text { text: "⠿ 拖曳移動"; font.pixelSize: 11; color: Theme.c.faint }
        Item { Layout.fillWidth: true }
        BarButton {
            icon: "pin"
            tint: Backend.topmost ? Theme.c.red : Theme.c.faint
            tip: Backend.topmost ? "取消置頂" : "永遠置頂"
            onClicked: Backend.topmost = !Backend.topmost
        }
        BarButton { icon: "minus"; tip: "縮小"; onClicked: bar.Window.window.showMinimized() }
        BarButton { icon: "close"; tip: "收到系統匣（繼續提醒）"; onClicked: bar.Window.window.close() }
    }
}
