import QtQuick

// 頁首：英文斜體小標 + 歪一點的大標題（帶錯位陰影）+ 斜彩帶
Item {
    id: root
    property string eyebrow: ""
    property string title: ""
    property int titleSize: 30
    implicitHeight: titleSize + 42

    Ribbon {
        x: Theme.c.dark ? -30 : -16
        width: root.width + (Theme.c.dark ? 60 : 36)
        y: Theme.c.ribbonTop + (root.titleSize - 30)
        height: Theme.c.ribbonH
        rotation: Theme.c.ribbonAngle
        Behavior on y { NumberAnimation { duration: 300 } }
        Behavior on height { NumberAnimation { duration: 300 } }
        Behavior on rotation { NumberAnimation { duration: 300 } }
    }
    Text {
        text: root.eyebrow
        font.family: Theme.c.display
        font.italic: true
        font.weight: Font.Black
        font.pixelSize: 13
        font.letterSpacing: 3
        color: Theme.c.accent
    }
    Item {
        y: 18
        width: titleText.implicitWidth + 4
        height: titleText.implicitHeight
        rotation: -3
        transformOrigin: Item.Left
        Text {
            x: Theme.c.dark ? 3 : 2; y: Theme.c.dark ? 3 : 2
            text: root.title
            font: titleText.font
            color: Theme.c.titleShadow
        }
        Text {
            id: titleText
            text: root.title
            font.family: Theme.c.serif
            font.weight: Font.Black
            font.pixelSize: root.titleSize
            font.letterSpacing: 2
            color: Theme.c.ink
        }
    }
}
