import QtQuick
import QtQuick.Window

// V
Window {
    id: win
    property var host
    visible: false
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    title: "Glyph Power"

    function present() { visible = true; showFullScreen(); raise(); requestActivate(); }
    function dismiss() { visible = false; }

    Overlay { anchors.fill: parent; host: win.host }
}
