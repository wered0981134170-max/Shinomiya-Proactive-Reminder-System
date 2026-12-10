import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Shapes

// 共用側欄（兩種模式都一樣）：黑底紅線、紅蝴蝶結、直書標題。
// 目前所在的頁面像一張被抽出來、歪著的牌。
Rectangle {
    id: rail
    property int current: 0
    signal navigate(int page)

    color: Theme.c.railBg
    Rectangle { anchors.right: parent.right; width: 2; height: parent.height; color: Theme.c.railLine }

    component NavCard: Item {
        id: nc
        property string label
        property string icon
        property bool active: false
        signal clicked()
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 56
        implicitHeight: 50
        Accessible.role: Accessible.Button
        Accessible.name: label

        Rectangle {          // 紅色硬陰影
            x: 3; y: 3; width: parent.width; height: parent.height; radius: 5
            color: Theme.c.red
            opacity: nc.active ? 1 : 0
            rotation: bg.rotation
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }
        Rectangle {
            id: bg
            anchors.fill: parent
            radius: 5
            color: nc.active ? Theme.c.railActive : (ma.containsMouse ? "#22F5F0E6" : "transparent")
            rotation: nc.active ? -5 : 0
            Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Column {
                anchors.centerIn: parent
                spacing: 3
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 18; height: 18
                    Suit { anchors.fill: parent; visible: nc.icon === "heart"; suit: "heart"; color: nc.active ? Theme.c.red : Theme.c.railInk }
                    Icon { anchors.fill: parent; visible: nc.icon !== "heart"; name: nc.icon; stroke: 1.5; color: nc.active ? Theme.c.red : Theme.c.railInk }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: nc.label
                    font.pixelSize: 10
                    font.bold: nc.active
                    color: nc.active ? "#1A0D12" : Theme.c.railInk
                }
            }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nc.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 14
        anchors.bottomMargin: 12
        spacing: 8

        // 大頭貼：沒上傳時是粉色虛線圓
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 44
            implicitHeight: 44
            Image {
                anchors.fill: parent
                source: Backend.avatarUrl
                visible: Backend.avatarUrl !== ""
                smooth: true
                mipmap: true
            }
            Shape {
                anchors.fill: parent
                visible: Backend.avatarUrl === ""
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Theme.c.pink; strokeWidth: 1.5; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [2.5, 2.5]
                    PathAngleArc { centerX: 22; centerY: 22; radiusX: 21; radiusY: 21; startAngle: 0; sweepAngle: 360 }
                }
            }
            Icon { anchors.centerIn: parent; visible: Backend.avatarUrl === ""; name: "plus"; color: Theme.c.pink; width: 14; height: 14 }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rail.navigate(4)
                ToolTip.visible: containsMouse
                ToolTip.text: "大頭貼（到個人化上傳）"
            }
        }

        Icon { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: -6; Layout.bottomMargin: -6; width: 34; height: 34; name: "bow"; color: Theme.c.red }

        Column {
            Layout.alignment: Qt.AlignHCenter
            spacing: 1
            Repeater {
                model: ["輝", "夜", "備", "忘"]
                Text {
                    width: 20
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.family: Theme.c.serif
                    font.pixelSize: 15
                    font.weight: Font.Black
                    color: Theme.c.ivory
                }
            }
        }

        Item { implicitHeight: 2 }
        Repeater {
            model: [
                { label: "本日の勝敗", icon: "heart", page: 0 },
                { label: "行事曆", icon: "clock", page: 1 },
                { label: "備忘錄", icon: "cardDiamond", page: 2 },
                { label: "備忘錄の敗北", icon: "cardBack", page: 3 }
            ]
            delegate: NavCard {
                required property var modelData
                label: modelData.label
                icon: modelData.icon
                active: rail.current === modelData.page || (modelData.page === 0 && rail.current === 5)
                onClicked: rail.navigate(modelData.page)
            }
        }

        Item { Layout.fillHeight: true }

        // 月亮：切換 冰輝夜 / 小輝夜
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 58
            implicitHeight: 44
            Accessible.role: Accessible.Button
            Accessible.name: "目前是" + Theme.c.modeName + "，按一下切換模式"
            Column {
                anchors.centerIn: parent
                spacing: 3
                Moon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 18; height: 18
                    color: Theme.c.moon
                    shadow: Theme.c.railBg
                    phase: Backend.stats.remaining === 0 ? 1 : 0.3
                    rotation: moonMa.pressed ? -40 : 0
                    Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Theme.c.modeName
                    font.pixelSize: 10
                    color: Theme.c.moon
                }
            }
            MouseArea {
                id: moonMa
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Backend.toggleMode()
            }
        }

        NavCard {
            label: "個人化"
            icon: "bowOutline"
            active: rail.current === 4
            onClicked: rail.navigate(4)
        }
    }
}
