import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

// A
Window {
    id: win
    title: typeof layerHost === "undefined" ? "Glyph OSD" : "Glyph OSD Overlay"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput | Qt.Tool
    color: "transparent"
    visible: typeof layerHost === "undefined"

    readonly property real u: Math.max(0.7, Math.min(1.25, (typeof layerHost === "undefined" ? Screen.height : hostScreenH) / 1080))
    function s(v) { return Math.round(v * u); }
    width: s(500)
    height: s(78)
    x: Math.round((Screen.width - width) / 2)
    y: Screen.height - height - s(60)

    readonly property color fg: "#ffffff"
    readonly property color pillBg: "#0d0d0d"
    readonly property color pillLine: "#2e2e2e"
    readonly property color dim: "#2a2a2a"
    readonly property color red: "#d71921"

    property string path: Qt.application.arguments.length > 0 ? Qt.application.arguments[Qt.application.arguments.length - 1] : ""
    property var lastSeq: undefined
    property string kind: "none"
    property string icon: ""
    property real value: 0
    property real maxv: 100
    property string text: ""
    property bool shown: false

    readonly property bool progress: kind === "progress"
    readonly property real f: progress ? Math.max(0, Math.min(1, value / Math.max(1, maxv))) : 0
    readonly property int n: 20
    readonly property int lit: Math.round(Math.min(value, 100) / 100 * n)
    readonly property bool muted: icon.indexOf("muted") >= 0 || (progress && value === 0)
    readonly property bool over: progress && value > 100
    readonly property color accent: (muted || over) ? red : fg
    readonly property string symbolic: icon === "" ? "" : (icon.indexOf("-symbolic") >= 0 ? icon : icon + "-symbolic")

    function handle(raw) {
        var j;
        try { j = JSON.parse(raw); } catch (e) { return; }
        if (lastSeq === undefined) { lastSeq = j.seq; return; }
        if (j.seq === lastSeq) return;
        lastSeq = j.seq;
        kind = j.kind; icon = j.icon || ""; text = j.text || "";
        value = Number(j.value) || 0; maxv = Number(j.max) || 100;
        shown = true;
        hideTimer.restart();
    }
    function poll() {
        if (path === "") return;
        var x = new XMLHttpRequest();
        x.onreadystatechange = function () { if (x.readyState === 4 && x.responseText) win.handle(x.responseText); };
        x.open("GET", "file://" + path);
        x.send();
    }
    Timer { interval: 200; repeat: true; running: true; onTriggered: win.poll() }
    Timer { id: hideTimer; interval: 1800; onTriggered: win.shown = false }

    Item {
        anchors.fill: parent
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: win.shown ? 120 : 220 } }
        transform: Translate { y: win.shown ? 0 : win.s(10); Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }

        Rectangle {
            id: pill
            anchors { fill: parent; margins: win.s(10) }
            radius: height / 2
            color: win.pillBg
            border { width: 1; color: win.pillLine }

            Kirigami.Icon {
                id: ico
                x: win.s(22)
                anchors.verticalCenter: parent.verticalCenter
                width: win.s(24); height: width
                source: win.symbolic
                fallback: win.icon
                isMask: true
                color: win.accent
            }

            Item {
                id: strip
                visible: win.progress
                x: ico.x + ico.width + win.s(16)
                anchors.verticalCenter: parent.verticalCenter
                width: numBox.x - x - win.s(16)
                height: win.s(18)
                readonly property real gap: win.s(4)
                readonly property real seg: (width - (win.n - 1) * gap) / win.n
                Row {
                    spacing: strip.gap
                    Repeater { model: win.n; Rectangle { width: strip.seg; height: strip.height; radius: win.s(2); color: win.dim } }
                }
                Row {
                    spacing: strip.gap
                    Repeater {
                        model: win.n
                        Rectangle {
                            required property int index
                            width: strip.seg; height: strip.height; radius: win.s(2)
                            color: index < win.lit ? win.accent : "transparent"
                            Behavior on color { ColorAnimation { duration: 90 } }
                        }
                    }
                }
            }

            Item {
                id: numBox
                x: parent.width - width - win.s(22)
                anchors.verticalCenter: parent.verticalCenter
                width: win.s(64); height: win.s(34)
                Text {
                    visible: win.progress
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignRight
                    verticalAlignment: Text.AlignVCenter
                    text: Math.round(win.value)
                    color: win.accent
                    font { family: "Doto"; pixelSize: win.s(32); bold: true }
                }
            }
            Text {
                visible: !win.progress
                anchors { left: ico.right; leftMargin: win.s(16); right: parent.right; rightMargin: win.s(22); verticalCenter: parent.verticalCenter }
                text: win.text
                elide: Text.ElideRight
                color: win.fg
                font { family: "Space Mono"; pixelSize: Math.max(11, win.s(15)); capitalization: Font.AllUppercase }
            }
        }
    }
}
