import QtQuick
import QtQuick.Window

// B
Window {
    id: win

    property var host
    title: "Glyph Shot"
    visible: false
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    width: 760; height: 150

    property int mode: 0
    property int timer: 0
    readonly property var modes: ["region", "window", "screen", "record"]
    readonly property var delays: [0, 3, 5, 10]
    function present() { visible = true; raise(); requestActivate(); keys.forceActiveFocus(); }
    function dismiss() { visible = false; }
    function nextTimer() { timer = (timer + 1) % 4; }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) win.host.close();
            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Right) win.mode = (win.mode + 1) % 4;
            else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left) win.mode = (win.mode + 3) % 4;
            else if (e.key === Qt.Key_Space) win.mode = 1;
            else if (e.key === Qt.Key_T) win.nextTimer();
            else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !e.isAutoRepeat) win.host.capture(win.mode, win.delays[win.timer]);
            else return;
            e.accepted = true;
        }

        Rectangle {
            id: pill
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 8 }
            width: row.width + 24; height: 64; radius: 32
            color: Glyph.s1
            border { width: 1; color: Glyph.s2 }
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    model: win.modes
                    Rectangle {
                        required property string modelData
                        required property int index
                        width: l.implicitWidth + 40; height: 46; radius: 23
                        color: win.mode === index ? Glyph.fg : "transparent"
                        Lb { id: l; anchors.centerIn: parent; text: parent.modelData; color: win.mode === index ? Glyph.ink : Glyph.grey }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { win.mode = index; win.host.capture(index, win.delays[win.timer]); } }
                    }
                }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 5; height: 5; radius: 2.5; color: Glyph.mute }
                Rectangle {
                    width: tl.implicitWidth + 40; height: 46; radius: 23
                    color: win.timer > 0 ? Glyph.s3 : "transparent"
                    Lb { id: tl; anchors.centerIn: parent; text: win.timer > 0 ? "timer " + win.delays[win.timer] + "s" : "timer"; color: win.timer > 0 ? Glyph.fg : Glyph.grey }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.nextTimer() }
                }
            }
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; top: pill.bottom; topMargin: 14 }
            width: hints.width + 44; height: 40; radius: 20
            color: Glyph.s1
            Row {
                id: hints
                anchors.centerIn: parent
                spacing: 22
                Lb { px: 11; text: "space window" }
                Lb { px: 11; text: "tab mode" }
                Lb { px: 11; text: "t timer" }
                Lb { px: 11; text: "↵ capture" }
                Lb { px: 11; text: "esc cancel" }
            }
        }
    }
}
