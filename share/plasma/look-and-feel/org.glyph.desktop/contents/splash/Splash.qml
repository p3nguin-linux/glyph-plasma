import QtQuick

// B
Rectangle {
    id: root
    color: "#000000"

    property int stage: 0
    readonly property color fg: "#F2F2F2"
    readonly property color s2: "#1A1A1A"
    readonly property color s3: "#2A2A2A"
    readonly property color mute: "#4A4A4A"
    readonly property color red: "#D71921"

    readonly property real sc: Math.max(0.5, Math.min(width / 1920, height / 1080))
    readonly property real d: 220 * sc
    readonly property int n: 16

    property real grid: 0
    property real build: 0
    property real core: 0
    property real sweep: 0
    property real label: 0

    NumberAnimation { running: true; target: root; property: "grid"; to: 1; duration: 200; easing.type: Easing.OutQuart }
    NumberAnimation { running: true; target: root; property: "core"; to: 1; duration: 180; easing.type: Easing.OutBack }
    SequentialAnimation {
        running: true
        PauseAnimation { duration: 60 }
        NumberAnimation { target: root; property: "build"; to: 1; duration: 420; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "label"; to: 1; duration: 160; easing.type: Easing.OutQuart }
    }
    NumberAnimation on sweep { running: root.build >= 1; from: 0; to: 1; duration: 600; loops: Animation.Infinite }

    Image {
        anchors.fill: parent
        opacity: root.grid
        fillMode: Image.Tile
        source: "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><circle cx="16" cy="16" r="1.5" fill="' + root.s2 + '"/></svg>')
    }

    Item {
        id: mark
        anchors.centerIn: parent
        width: root.d
        height: root.d

        Repeater {
            model: root.n
            Rectangle {
                required property int index
                readonly property real a: index / root.n * 2 * Math.PI - Math.PI / 2
                readonly property bool shown: index < Math.round(root.build * root.n)
                readonly property real dist: Math.abs(((index / root.n - root.sweep) % 1 + 1.5) % 1 - 0.5)
                x: mark.width / 2 * (1 + Math.cos(a)) - width / 2
                y: mark.height / 2 * (1 + Math.sin(a)) - height / 2
                width: Math.max(4, Math.round(14 * root.sc))
                height: width
                radius: width / 2
                scale: shown ? 1 : 0.2
                color: !shown ? root.s3 : (root.build >= 1 && dist < 0.07 ? root.fg : root.build >= 1 && dist < 0.14 ? root.grey : root.mute)
                readonly property color grey: "#8C8C8C"
                opacity: shown ? 1 : 0.5
                Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 60 } }
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: Math.max(8, Math.round(38 * root.sc / 2) * 2)
            height: width
            radius: width / 2
            color: root.build >= 1 ? root.fg : root.red
            scale: root.core
            Behavior on color { ColorAnimation { duration: 300 } }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: mark.y + mark.height + 70 * root.sc
        text: "GLYPH"
        opacity: root.label
        color: root.mute
        font { family: "Space Mono"; pixelSize: Math.max(10, Math.round(14 * root.sc)); letterSpacing: Math.max(10, Math.round(14 * root.sc)) * 0.4 }
    }
}
