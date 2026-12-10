import QtQuick

// 月亮：phase 0 = 新月、0.5 = 半月、1 = 滿月
Canvas {
    id: root
    property real phase: 0.35
    property color color: "#C9A24D"
    property color shadow: "#131317"
    implicitWidth: 20
    implicitHeight: 20
    antialiasing: true
    onPhaseChanged: requestPaint()
    onColorChanged: requestPaint()
    onShadowChanged: requestPaint()
    Behavior on phase { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var r = Math.min(width, height) / 2 - 1
        var cx = width / 2, cy = height / 2
        ctx.fillStyle = root.color
        ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill()
        if (root.phase < 0.999) {
            // 用一個偏移的圓「咬掉」一部分；phase 越大偏移越遠
            var off = r * 2 * root.phase + r * 0.15
            ctx.fillStyle = root.shadow
            ctx.beginPath(); ctx.arc(cx + off, cy - r * 0.25 * (1 - root.phase), r * 0.95, 0, Math.PI * 2); ctx.fill()
        }
    }
}
