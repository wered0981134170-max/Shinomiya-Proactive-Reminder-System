import QtQuick
import QtQuick.Shapes

// 整個視窗的背景。兩種模式交叉淡入淡出。
//   冰輝夜：黑紅斜條紋 + 會呼吸的紅線節點 + 飄著的一張牌 + 棋盤地板
//   小輝夜：粉橘夕陽 + 上下飄的光澤紅氣球 + 愛心氣球 + 欄杆
Item {
    id: root
    property real railWidth: 72

    // ---------------------------------------------------------- 冰輝夜
    Item {
        id: night
        anchors.fill: parent
        opacity: Theme.c.dark ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 500 } }

        Canvas {        // 斜條紋
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.fillStyle = "#1A0D12"
                ctx.fillRect(0, 0, width, height)
                ctx.save()
                ctx.translate(width / 2, height / 2)
                ctx.rotate(-55 * Math.PI / 180)
                ctx.fillStyle = "#25101A"
                var span = Math.max(width, height) * 1.5
                for (var x = -span; x < span; x += 92)
                    ctx.fillRect(x, -span, 46, span * 2)
                ctx.restore()
            }
        }
        Shape {         // 紅線
            anchors.fill: parent
            opacity: 0.5
            ShapePath {
                strokeColor: "#C4283C"; strokeWidth: 1; fillColor: "transparent"
                PathSvg { path: "M72 130 L250 40 L440 160 M120 680 L300 480 L440 530 M250 40 L370 310 L300 480" }
            }
        }
        Repeater {      // 節點，輪流呼吸
            model: [Qt.point(250, 40), Qt.point(370, 310), Qt.point(300, 480)]
            Rectangle {
                x: modelData.x - 4; y: modelData.y - 4
                width: 8; height: 8; radius: 4
                color: "#E0303F"
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: night.visible
                    PauseAnimation { duration: index * 700 }
                    NumberAnimation { to: 0.35; duration: 1200; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 1200; easing.type: Easing.InOutSine }
                }
            }
        }
        Item {          // 飄著的 K♥
            x: 380; y: 28
            width: 40; height: 56
            opacity: 0.85
            SequentialAnimation on rotation {
                loops: Animation.Infinite
                running: night.visible
                NumberAnimation { from: 14; to: 22; duration: 3200; easing.type: Easing.InOutSine }
                NumberAnimation { from: 22; to: 14; duration: 3200; easing.type: Easing.InOutSine }
            }
            Rectangle { anchors.fill: parent; radius: 5; color: "#F5F0E6" }
            Text { x: 6; y: 2; text: "K"; font.family: Theme.c.display; font.weight: Font.Black; font.pixelSize: 13; color: "#8C1C2B" }
            Suit { x: 12; y: 22; width: 17; height: 17; suit: "heart"; color: "#C4283C" }
        }
        Checker {       // 棋盤地板
            x: root.railWidth
            width: root.width - root.railWidth
            height: 46
            anchors.bottom: parent.bottom
            opacity: 0.5
        }
    }

    // ---------------------------------------------------------- 小輝夜
    Item {
        id: sunset
        anchors.fill: parent
        opacity: Theme.c.dark ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 500 } }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#E7869C" }
                GradientStop { position: 0.40; color: "#F2AEB7" }
                GradientStop { position: 0.78; color: "#F8D3BE" }
                GradientStop { position: 1.0; color: "#FBE3C2" }
            }
        }
        Shape {         // 欄杆
            anchors.fill: parent
            opacity: 0.25
            ShapePath {
                strokeColor: "#3A2330"; strokeWidth: 3; fillColor: "transparent"
                PathSvg { path: "M72 620 L440 530 M72 660 L440 570" }
            }
        }

        component Balloon: Item {
            id: bal
            property real size: 90
            property real baseY: 0
            property int period: 4000
            property real stringLength: 0
            width: size; height: size
            y: baseY
            SequentialAnimation on y {
                loops: Animation.Infinite
                running: sunset.visible
                NumberAnimation { from: bal.baseY; to: bal.baseY - 10; duration: bal.period; easing.type: Easing.InOutSine }
                NumberAnimation { from: bal.baseY - 10; to: bal.baseY; duration: bal.period; easing.type: Easing.InOutSine }
            }
            Rectangle {   // 細繩
                visible: bal.stringLength > 0
                x: bal.size / 2; y: bal.size - 2
                width: 1.2; height: bal.stringLength
                color: "#CCFFFFFF"
            }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: RadialGradient {
                        centerX: bal.size * 0.35; centerY: bal.size * 0.3; centerRadius: bal.size * 0.75
                        focalX: bal.size * 0.35; focalY: bal.size * 0.3
                        GradientStop { position: 0.0; color: "#FFE2E2" }
                        GradientStop { position: 0.10; color: "#F26A74" }
                        GradientStop { position: 0.45; color: "#E8424F" }
                        GradientStop { position: 1.0; color: "#A3121F" }
                    }
                    PathAngleArc { centerX: bal.size / 2; centerY: bal.size / 2; radiusX: bal.size / 2; radiusY: bal.size / 2; startAngle: 0; sweepAngle: 360 }
                }
            }
        }

        Balloon { x: 340; baseY: -36; size: 110; period: 4200; opacity: 0.85 }
        Balloon { x: 392; baseY: 300; size: 84; period: 3600; stringLength: 120; opacity: 0.8 }
        Item {          // 愛心氣球
            x: 330; y: 556
            width: 64; height: 60
            rotation: -14
            SequentialAnimation on y {
                loops: Animation.Infinite
                running: sunset.visible
                NumberAnimation { from: 556; to: 546; duration: 3000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 546; to: 556; duration: 3000; easing.type: Easing.InOutSine }
            }
            Suit { anchors.fill: parent; suit: "heart"; color: "#D92B3A" }
            Rectangle { x: 13; y: 12; width: 12; height: 7; radius: 4; rotation: -30; color: "#D9FFE6E6" }
        }
    }
}
