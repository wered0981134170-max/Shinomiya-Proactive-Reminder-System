import QtQuick

// 粉紅條紋彩帶。stripes = [[顏色, 寬度], ...] 依序重複
Item {
    id: root
    property var stripes: Theme.c.dark
        ? [["#F6A3B4", 14], ["#F7C9D3", 4], ["#F6A3B4", 14], ["#FFFFFF", 2]]
        : [["#F27C95", 18], ["#FFD6DE", 3], ["#F27C95", 18], ["#FFFFFF", 2]]
    property bool shadow: true
    property real offset: 0          // 可做成緩緩流動

    Rectangle {
        visible: root.shadow
        anchors.fill: parent
        anchors.topMargin: 4
        anchors.bottomMargin: -4
        color: Theme.c.dark ? "#66000000" : "#408C1C2B"
    }
    Canvas {
        id: cv
        anchors.fill: parent
        onWidthChanged: requestPaint()
        Connections { target: root; function onStripesChanged() { cv.requestPaint() } function onOffsetChanged() { cv.requestPaint() } }
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var total = 0
            for (var i = 0; i < root.stripes.length; i++) total += root.stripes[i][1]
            var x = -(root.offset % total)
            while (x < width) {
                for (var j = 0; j < root.stripes.length; j++) {
                    ctx.fillStyle = root.stripes[j][0]
                    ctx.fillRect(x, 0, root.stripes[j][1] + 0.5, height)
                    x += root.stripes[j][1]
                }
            }
        }
    }
}
