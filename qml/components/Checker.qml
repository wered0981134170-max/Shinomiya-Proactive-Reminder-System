import QtQuick

// 黑紅棋盤（地板、牌背）
Canvas {
    id: root
    property real cell: 11.5
    property color colorA: "#8C1C2B"
    property color colorB: "#120A0D"
    onColorAChanged: requestPaint()
    onColorBChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.fillStyle = colorB
        ctx.fillRect(0, 0, width, height)
        ctx.fillStyle = colorA
        for (var y = 0, r = 0; y < height; y += cell, r++)
            for (var x = (r % 2) * cell; x < width; x += cell * 2)
                ctx.fillRect(x, y, cell, cell)
    }
}
