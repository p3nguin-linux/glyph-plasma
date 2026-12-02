import QtQuick
import QtQuick.Window

// V
Window {
    id: win
    property var host
    visible: false
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    title: "Glyph Quick"

    function present() { hideT.stop(); visible = true; showFullScreen(); raise(); requestActivate(); }
    function dismiss() { hideT.restart(); }
    Timer { id: hideT; interval: 420; onTriggered: win.visible = false }

    QuickPanel { anchors.fill: parent; host: win.host }
}
