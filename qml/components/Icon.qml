import QtQuick

// 線條圖示（20×20 座標系），顏色跟著主題重畫
Canvas {
    id: root
    property string name: "target"
    property color color: "white"
    property real stroke: 1.5
    implicitWidth: 20
    implicitHeight: 20
    antialiasing: true
    onColorChanged: requestPaint()
    onNameChanged: requestPaint()
    onWidthChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var s = Math.min(width, height) / 20
        ctx.scale(s, s)
        ctx.strokeStyle = root.color
        ctx.fillStyle = root.color
        ctx.lineWidth = root.stroke
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        function circle(x, y, r) { ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.stroke() }
        function dot(x, y, r) { ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill() }
        function line(pts) {
            ctx.beginPath(); ctx.moveTo(pts[0], pts[1])
            for (var i = 2; i < pts.length; i += 2) ctx.lineTo(pts[i], pts[i + 1])
            ctx.stroke()
        }
        switch (root.name) {
        case "target":       // 弓道的靶
            circle(10, 10, 7.5); circle(10, 10, 4); dot(10, 10, 1.4); break
        case "calendar":
            ctx.beginPath(); ctx.rect(3, 4.5, 14, 12.5); ctx.stroke()
            line([3, 8.5, 17, 8.5]); line([7, 2.5, 7, 6]); line([13, 2.5, 13, 6]); break
        case "memo":         // 書籤
            line([5, 3, 15, 3, 15, 17, 10, 13.5, 5, 17, 5, 3]); break
        case "arrow":        // 箭
            line([3, 17, 15, 5]); line([15, 5, 17.5, 2.5]); line([15, 5, 12.5, 3.5]); line([15, 5, 16.5, 7.5]); break
        case "arrowFly":     // 往左飛的箭
            line([19, 10, 2, 10]); line([2, 10, 6, 7]); line([2, 10, 6, 13])
            line([19, 10, 16, 7]); line([19, 10, 16, 13]); line([16, 10, 13, 7]); line([16, 10, 13, 13]); break
        case "crest":        // 個人化：家紋
            circle(10, 10, 7.5); line([10, 2.5, 10, 17.5]); line([2.5, 10, 17.5, 10]); dot(10, 10, 3); break
        case "plus":
            line([10, 4, 10, 16]); line([4, 10, 16, 10]); break
        case "minus":
            line([4, 10, 16, 10]); break
        case "close":
            line([5, 5, 15, 15]); line([15, 5, 5, 15]); break
        case "pin":
            line([10, 17, 10, 4]); line([5, 9, 10, 4, 15, 9]); break
        case "chevL":
            line([12, 4, 6, 10, 12, 16]); break
        case "chevR":
            line([8, 4, 14, 10, 8, 16]); break
        case "check":
            line([4, 10.5, 8.5, 15, 16, 5.5]); break
        case "clock":        // 行事曆：時鐘
            circle(10, 10, 7.5); line([10, 5, 10, 10, 13.3, 11.7]); break
        case "cardDiamond":  // 備忘錄：一張方塊牌
            ctx.beginPath(); ctx.rect(4.5, 2.5, 11, 15); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(10, 7); ctx.lineTo(12.2, 10); ctx.lineTo(10, 13); ctx.lineTo(7.8, 10); ctx.closePath(); ctx.fill(); break
        case "cardBack":     // 備忘錄の敗北：翻過來的牌
            ctx.fillStyle = "#8C1C2B"; ctx.fillRect(4.5, 2.5, 11, 15)
            ctx.beginPath(); ctx.rect(4.5, 2.5, 11, 15); ctx.stroke()
            ctx.strokeStyle = "#120A0D"; ctx.lineWidth = 1
            line([4.5, 7.5, 15.5, 7.5]); line([4.5, 12.5, 15.5, 12.5]); line([8.2, 2.5, 8.2, 17.5]); line([11.8, 2.5, 11.8, 17.5]); break
        case "bow":          // 蝴蝶結（實心）
            ctx.beginPath(); ctx.moveTo(10, 10); ctx.lineTo(2, 5); ctx.quadraticCurveTo(0, 10, 2, 15); ctx.closePath(); ctx.fill()
            ctx.beginPath(); ctx.moveTo(10, 10); ctx.lineTo(18, 5); ctx.quadraticCurveTo(20, 10, 18, 15); ctx.closePath(); ctx.fill()
            dot(10, 10, 2); break
        case "bowOutline":   // 個人化：蝴蝶結（線條）
            ctx.beginPath(); ctx.moveTo(10, 10); ctx.lineTo(2, 5); ctx.quadraticCurveTo(0, 10, 2, 15); ctx.closePath(); ctx.stroke()
            ctx.beginPath(); ctx.moveTo(10, 10); ctx.lineTo(18, 5); ctx.quadraticCurveTo(20, 10, 18, 15); ctx.closePath(); ctx.stroke(); break
        }
    }
}
