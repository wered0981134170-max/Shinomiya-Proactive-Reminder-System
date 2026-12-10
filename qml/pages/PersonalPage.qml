import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Shapes
import "../components"

// 個人化（身支度）：大頭貼、心境模式（冰輝夜 / 小輝夜）、便利貼視窗設定
Item {
    id: page

    FileDialog {
        id: picker
        title: "選擇大頭貼"
        nameFilters: ["圖片 (*.png *.jpg *.jpeg *.webp *.bmp)"]
        onAccepted: Backend.setAvatar(selectedFile.toString())
    }

    component SmallButton: Rectangle {
        id: sb
        property string text
        property bool primary: false
        signal clicked()
        implicitWidth: lbl.implicitWidth + 22
        implicitHeight: 28
        radius: 4
        color: primary ? Theme.c.btn : (ma.containsMouse ? "#22808080" : "transparent")
        border.color: primary ? Theme.c.btn : Theme.c.line
        Accessible.role: Accessible.Button
        Accessible.name: text
        Text { id: lbl; anchors.centerIn: parent; text: sb.text; font.pixelSize: 12; font.bold: sb.primary; color: sb.primary ? Theme.c.btnInk : Theme.c.sub }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sb.clicked() }
    }

    // 模式預覽卡：裡面是那個模式的迷你畫面
    component ModeCard: Item {
        id: mc
        property string mode
        property string name
        property string desc
        readonly property bool selected: Theme.mode === mode
        Layout.fillWidth: true
        implicitHeight: 112
        opacity: selected ? 1 : 0.72
        rotation: selected ? -2 : 1.5
        Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Accessible.role: Accessible.RadioButton
        Accessible.name: name
        Accessible.checked: selected
        CardBase {
            anchors.fill: parent
            radius: 8
            borderWidth: 2
            borderColor: mc.selected ? Theme.c.red : "transparent"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 4
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    clip: true
                    // 冰輝夜的迷你畫面
                    Rectangle {
                        anchors.fill: parent
                        visible: mc.mode === "ice"
                        radius: 5
                        color: "#1A0D12"
                        Repeater { model: 6; Rectangle { x: index * 28 - 20; y: -10; width: 14; height: 80; rotation: 35; color: "#25101A" } }
                        Rectangle { x: 10; y: 10; width: 24; height: 34; radius: 3; color: "#F5F0E6"; rotation: -8 }
                        Rectangle { x: 38; y: 12; width: 24; height: 34; radius: 3; color: "#F5F0E6"; rotation: 6 }
                        Ribbon { x: -10; width: parent.width + 20; y: 40; height: 7; rotation: -7; shadow: false; stripes: [["#F6A3B4", 8], ["#FFFFFF", 2]] }
                    }
                    // 小輝夜的迷你畫面
                    Rectangle {
                        anchors.fill: parent
                        visible: mc.mode === "sunny"
                        radius: 5
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#E7869C" }
                            GradientStop { position: 1; color: "#F8D3BE" }
                        }
                        Rectangle { x: parent.width - 34; y: 5; width: 26; height: 26; radius: 13; color: "#D92B3A" }
                        Rectangle { x: parent.width - 28; y: 9; width: 7; height: 5; radius: 3; color: "#FFE2E2" }
                        Rectangle { x: 12; y: 12; width: 24; height: 34; radius: 4; color: "#FFFDFB"; rotation: -6 }
                        Ribbon { x: -10; width: parent.width + 20; y: 44; height: 5; rotation: -3; shadow: false; stripes: [["#F27C95", 8], ["#FFFFFF", 2]] }
                    }
                }
                RowLayout {
                    Text { text: mc.name; font.family: Theme.c.serif; font.weight: Font.Black; font.pixelSize: 15; color: Theme.c.cardInk; Layout.fillWidth: true }
                    Rectangle {
                        visible: mc.selected
                        implicitWidth: 40; implicitHeight: 16; radius: 3
                        color: Theme.c.red
                        Text { anchors.centerIn: parent; text: "使用中"; font.pixelSize: 10; font.bold: true; color: "#FFFFFF" }
                    }
                }
                Text { text: mc.desc; font.pixelSize: 11; color: Theme.c.cardMuted }
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Backend.setMode(mc.mode) }
    }

    component SettingRow: RowLayout {
        id: sr
        property string label
        property bool last: false
        Layout.fillWidth: true
        Layout.preferredHeight: 40
        Text { text: sr.label; font.pixelSize: 13; color: Theme.c.ink; Layout.fillWidth: true }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 14
        spacing: 10

        PageHeader { Layout.fillWidth: true; eyebrow: "SETTINGS · 身支度"; title: "個人化" }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 96
            radius: 10
            color: Theme.c.panel
            border.color: Theme.c.line
            RowLayout {
                anchors.fill: parent
                anchors.margins: 13
                spacing: 16
                Item {
                    implicitWidth: 70
                    implicitHeight: 70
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
                            strokeColor: Theme.c.accent; strokeWidth: 1.5; fillColor: "transparent"
                            strokeStyle: ShapePath.DashLine; dashPattern: [3, 3]
                            PathAngleArc { centerX: 35; centerY: 35; radiusX: 34; radiusY: 34; startAngle: 0; sweepAngle: 360 }
                        }
                    }
                    Icon { anchors.centerIn: parent; visible: Backend.avatarUrl === ""; name: "plus"; color: Theme.c.accent; width: 20; height: 20 }
                    Icon { x: 46; y: -12; width: 34; height: 34; rotation: 18; name: "bow"; color: Theme.c.red }
                }
                ColumnLayout {
                    spacing: 7
                    Text { text: "大頭貼"; font.pixelSize: 14; font.bold: true; color: Theme.c.ink }
                    RowLayout {
                        spacing: 6
                        SmallButton { text: "上傳圖片"; primary: true; onClicked: picker.open() }
                        SmallButton { text: "移除"; onClicked: Backend.clearAvatar() }
                    }
                    Text { text: "PNG / JPG，自動裁成圓形"; font.pixelSize: 11; color: Theme.c.sub }
                }
            }
        }

        RowLayout {
            spacing: 6
            Text { text: "心境模式"; font.pixelSize: 12; font.weight: Font.Black; color: Theme.c.accent }
            Text { text: "· 側欄月亮也能切換"; font.pixelSize: 12; color: Theme.c.sub }
        }
        RowLayout {
            spacing: 12
            ModeCard { mode: "ice"; name: "冰輝夜"; desc: "深色 · 夜の賭場" }
            ModeCard { mode: "sunny"; name: "小輝夜"; desc: "淺色 · 夕焼け風船" }
        }

        Text { text: "便利貼視窗"; font.pixelSize: 12; font.weight: Font.Black; color: Theme.c.accent; Layout.topMargin: 2 }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: settings.implicitHeight + 4
            radius: 10
            color: Theme.c.panel
            border.color: Theme.c.line
            ColumnLayout {
                id: settings
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 0
                SettingRow {
                    label: "永遠置頂"
                    Toggle { label: "永遠置頂"; checked: Backend.topmost; onToggled: (v) => Backend.topmost = v }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.c.line }
                SettingRow {
                    label: "開機自動啟動"
                    Toggle { label: "開機自動啟動"; checked: Backend.autostart; onToggled: (v) => Backend.autostart = v }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.c.line }
                SettingRow {
                    label: "不透明度"
                    Slider {
                        id: op
                        Layout.preferredWidth: 150
                        from: 0.4; to: 1.0
                        value: Backend.opacity
                        onMoved: Backend.opacity = value
                        Accessible.name: "不透明度"
                        background: Rectangle {
                            x: op.leftPadding; y: op.topPadding + op.availableHeight / 2 - height / 2
                            width: op.availableWidth; height: 4; radius: 2; color: "#59808080"
                            Rectangle { width: op.visualPosition * parent.width; height: parent.height; radius: 2; color: Theme.c.red }
                        }
                        handle: Suit {
                            x: op.leftPadding + op.visualPosition * (op.availableWidth - width)
                            y: op.topPadding + op.availableHeight / 2 - height / 2
                            width: 18; height: 18
                            suit: "heart"
                            color: Theme.c.red
                            stroke: "#FFFFFF"
                            strokeWidth: 1.5
                        }
                    }
                }
            }
        }
        Item { Layout.fillHeight: true }
    }
}
