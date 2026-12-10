import QtQuick

// 等級標籤：備忘錄是方角、行事曆是圓角
Rectangle {
    id: root
    property string level: "normal"
    property string text: ""
    property bool round: level === "plain" || level === "special"
    width: 38
    height: 20
    radius: round ? height / 2 : 3
    color: Theme.c[level] || Theme.c.normal
    Text {
        anchors.centerIn: parent
        text: root.text
        font.pixelSize: 11
        font.bold: true
        color: Theme.c[root.level + "Ink"] || "#F5F0E6"
    }
}
