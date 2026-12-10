import QtQuick
import QtQuick.Shapes

// 撲克牌花色：heart ♥ / diamond ♦ / spade ♠ / club ♣（24×24 座標，向量繪製）
Item {
    id: root
    property string suit: "heart"
    property color color: "#C4283C"
    property color stroke: "transparent"
    property real strokeWidth: 0
    implicitWidth: 14
    implicitHeight: 14

    readonly property var paths: ({
        heart: "M12 21C5 15.5 2 12 2 8.2 2 5.3 4.3 3 7.1 3 9 3 10.9 4.1 12 5.8 13.1 4.1 15 3 16.9 3 19.7 3 22 5.3 22 8.2 22 12 19 15.5 12 21Z",
        diamond: "M12 2L20 12L12 22L4 12Z",
        spade: "M12 2C9 6.5 3 9.5 3 14 3 16.8 5.2 18.5 7.5 18.5 9.2 18.5 10.6 17.6 11.3 16.4 11 18.6 10 20.6 8.5 22H15.5C14 20.6 13 18.6 12.7 16.4 13.4 17.6 14.8 18.5 16.5 18.5 18.8 18.5 21 16.8 21 14 21 9.5 15 6.5 12 2Z",
        club: "M12 2.5C9.7 2.5 7.8 4.4 7.8 6.7 7.8 7.3 7.9 7.8 8.1 8.3 7.6 8.1 7.1 8 6.6 8 4.3 8 2.4 9.9 2.4 12.2 2.4 14.5 4.3 16.4 6.6 16.4 8.2 16.4 9.6 15.5 10.4 14.2 10.3 17 9.4 19.6 7.8 21.5H16.2C14.6 19.6 13.7 17 13.6 14.2 14.4 15.5 15.8 16.4 17.4 16.4 19.7 16.4 21.6 14.5 21.6 12.2 21.6 9.9 19.7 8 17.4 8 16.9 8 16.4 8.1 15.9 8.3 16.1 7.8 16.2 7.3 16.2 6.7 16.2 4.4 14.3 2.5 12 2.5Z"
    })

    Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: root.color
        strokeColor: root.stroke
        strokeWidth: root.strokeWidth
        scale: Qt.size(root.width / 24, root.height / 24)
        PathSvg { path: root.paths[root.suit] || root.paths.heart }
    }
    }
}
