import QtQuick

// 換頁動畫：兩張大牌背從左右兩側滑進來蓋住畫面 → 換頁 → 再滑開
Item {
    id: shoji
    property int target: 0
    signal switchNow(int page)
    visible: anim.running
    clip: true

    function play(p) {
        target = p
        anim.restart()
    }

    component Door: Rectangle {
        width: shoji.width / 2 + 2
        height: shoji.height + 20
        y: -10
        radius: 8
        color: Theme.c.ivory
        Checker { anchors.fill: parent; anchors.margins: 6; cell: 14 }
        Rectangle {        // 牌背中間的小愛心徽章
            anchors.centerIn: parent
            width: 34; height: 34; radius: 17
            color: Theme.c.ivory
            Suit { anchors.centerIn: parent; width: 18; height: 18; suit: "heart"; color: Theme.c.red }
        }
    }

    Door { id: left; x: -width; rotation: 0 }
    Door { id: right; x: shoji.width; rotation: 0 }

    SequentialAnimation {
        id: anim
        ParallelAnimation {
            NumberAnimation { target: left; property: "x"; from: -left.width; to: 0; duration: 140; easing.type: Easing.InCubic }
            NumberAnimation { target: right; property: "x"; from: shoji.width; to: shoji.width / 2 - 2; duration: 140; easing.type: Easing.InCubic }
            NumberAnimation { target: left; property: "rotation"; from: -8; to: 0; duration: 140 }
            NumberAnimation { target: right; property: "rotation"; from: 8; to: 0; duration: 140 }
        }
        ScriptAction { script: shoji.switchNow(shoji.target) }
        PauseAnimation { duration: 60 }
        ParallelAnimation {
            NumberAnimation { target: left; property: "x"; to: -left.width; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: right; property: "x"; to: shoji.width; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: left; property: "rotation"; to: 6; duration: 180 }
            NumberAnimation { target: right; property: "rotation"; to: -6; duration: 180 }
        }
    }
}
