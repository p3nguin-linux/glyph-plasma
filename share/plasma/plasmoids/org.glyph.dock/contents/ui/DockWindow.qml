import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

// V
Window {
    id: dock

    property var host
    title: "Glyph Dock"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    color: "transparent"
    visible: host && host.count > 0 && !host.fullscreenActive

    readonly property int n: host ? host.count : 0
    readonly property real maxH: Math.max(240, Screen.height - 140)
    readonly property real cell: Math.max(28, Math.min(52, (maxH - 24) / Math.max(1, n)))
    readonly property real tile: cell - 8
    readonly property real fullH: Math.min(maxH, n * cell + 24)
    readonly property real dotsH: n * 14 + 24
    readonly property int edge: 10

    property bool dragging: false
    property bool wantOpen: hov.hovered || dragging
    property bool wide: false
    onWantOpenChanged: {
        if (wantOpen) { shrink.stop(); closeDelay.stop(); wide = true; }
        else closeDelay.restart();
    }
    Timer { id: closeDelay; interval: 450; onTriggered: if (!dock.wantOpen) { dock.opened = false; shrink.restart(); } }
    Timer { id: shrink; interval: 240; onTriggered: if (!dock.wantOpen) dock.wide = false }
    property bool opened: false
    onWideChanged: if (wide) opened = true

    width: wide ? 68 + edge + 6 : 24
    height: Math.round(opened ? fullH : Math.max(dotsH, 140))

    Item {
        anchors.fill: parent

        HoverHandler { id: hov }

        Rectangle {
            id: pill
            anchors { right: parent.right; rightMargin: dock.edge; verticalCenter: parent.verticalCenter }
            width: dock.opened ? 68 : 12
            height: dock.opened ? dock.fullH : dock.dotsH
            radius: Math.min(width / 2, 34)
            color: Glyph.s1
            opacity: dock.opened ? 1 : 0.55
            border { width: 1; color: Glyph.s2 }
            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        Column {
            visible: !dock.opened
            anchors { horizontalCenter: pill.horizontalCenter; verticalCenter: pill.verticalCenter }
            spacing: 8
            Repeater {
                model: dock.host ? dock.host.model : null
                Rectangle {
                    required property var model
                    readonly property bool shut: model.IsLauncher === true
                    width: 6
                    height: 6
                    radius: 3
                    color: shut ? "transparent" : model.IsActive === true ? Glyph.fg : model.IsDemandingAttention === true ? Glyph.red : Glyph.mute
                    border { width: shut ? 1 : 0; color: Glyph.mute }
                }
            }
        }

        ListView {
            id: list
            visible: dock.opened
            opacity: dock.opened ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            anchors { top: pill.top; bottom: pill.bottom; left: pill.left; right: pill.right; topMargin: 12; bottomMargin: 12 }
            clip: false
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            model: dock.host ? dock.host.model : null
            displaced: Transition { NumberAnimation { properties: "y"; duration: 150; easing.type: Easing.OutCubic } }
            move: Transition { NumberAnimation { properties: "y"; duration: 150; easing.type: Easing.OutCubic } }

            delegate: Item {
                id: row
                required property int index
                required property var model
                readonly property bool active: model.IsActive === true
                readonly property bool shut: model.IsLauncher === true
                readonly property bool pinned: { dock.host.pinsRev; return dock.host.isPinned(index); }
                property bool dragging: false
                property real absY: 0
                width: list.width
                height: dock.cell
                z: dragging ? 10 : 0

                Rectangle {
                    id: circ
                    anchors.centerIn: parent
                    width: dock.tile
                    height: width
                    radius: width / 2
                    color: row.active ? Glyph.fg : (ma.containsMouse || row.dragging) ? Glyph.s3 : Glyph.s2
                    opacity: row.shut ? 0.5 : 1
                    scale: row.dragging ? 1.12 : 1
                    border { width: row.pinned && !row.active ? 1 : 0; color: Glyph.mute }
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    transform: Translate { y: row.dragging ? row.absY - (row.y + row.height / 2) : 0 }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: Math.round(parent.width * 0.62)
                        height: width
                        source: row.model.decoration
                        layer.enabled: !row.active && !ma.containsMouse && !row.dragging
                        layer.effect: Dm { step: 3 }
                    }
                    Rectangle {
                        visible: row.model.IsDemandingAttention === true
                        anchors { top: parent.top; right: parent.right }
                        width: 10
                        height: 10
                        radius: 5
                        color: Glyph.red
                    }
                    Rectangle {
                        visible: !row.shut
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: -6 }
                        width: 3
                        height: 3
                        radius: 1.5
                        color: row.active ? Glyph.fg : Glyph.mute
                    }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    property real sy: 0
                    onPressed: mouse => { sy = mouse.y; }
                    onPositionChanged: mouse => {
                        if (!(pressedButtons & Qt.LeftButton)) return;
                        if (!row.dragging && Math.abs(mouse.y - sy) > 10) { row.dragging = true; dock.dragging = true; }
                        if (row.dragging) {
                            row.absY = ma.mapToItem(list.contentItem, mouse.x, mouse.y).y;
                            const t = Math.max(0, Math.min(list.count - 1, Math.floor(row.absY / dock.cell)));
                            if (t !== row.index) dock.host.move(row.index, t);
                        }
                    }
                    onReleased: mouse => {
                        if (row.dragging) { row.dragging = false; dock.dragging = false; dock.host.savePins(); return; }
                        if (mouse.button === Qt.LeftButton) dock.host.activate(row.index);
                        else if (mouse.button === Qt.MiddleButton) dock.host.close(row.index);
                        else if (mouse.button === Qt.RightButton) dock.host.togglePin(row.index);
                    }
                    onCanceled: { if (row.dragging) { row.dragging = false; dock.dragging = false; dock.host.savePins(); } }
                }
            }
        }
    }
}
