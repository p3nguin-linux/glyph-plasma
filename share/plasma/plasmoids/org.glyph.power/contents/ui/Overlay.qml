import QtQuick
import QtQuick.Window

// C
Item {
    id: ov

    property var host
    readonly property real u: Math.max(0.4, Math.min(width / 1920, height / 1080))
    function s(v) { return Math.round(v * u); }

    focus: true
    opacity: host && host.shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) host.close();
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) host.step(-1);
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_J || e.key === Qt.Key_Tab) host.step(1);
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !e.isAutoRepeat && host.shown) host.accept();
        else return;
        e.accepted = true;
    }

    Rectangle { anchors.fill: parent; color: Glyph.fade(Glyph.bg, 0.96) }
    MouseArea { anchors.fill: parent; onClicked: ov.host.close() }

    Column {
        x: ov.s(240)
        anchors.verticalCenter: parent.verticalCenter
        spacing: ov.s(26)
        Repeater {
            model: ov.host ? ov.host.items : []
            Item {
                id: it
                required property var modelData
                required property int index
                readonly property bool on: ov.host.sel === index
                width: row.implicitWidth
                height: row.implicitHeight
                Row {
                    id: row
                    spacing: ov.s(30)
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: it.on ? ov.s(30) : 0
                        height: ov.s(30)
                        radius: height / 2
                        color: Glyph.red
                        opacity: it.on ? 1 : 0
                        Behavior on width { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
                        Behavior on opacity { NumberAnimation { duration: Glyph.t } }
                    }
                    Num {
                        text: it.modelData.label
                        snap: false
                        px: it.on ? 168 * ov.u : 66 * ov.u
                        color: it.on ? Glyph.fg : Glyph.mute
                        Behavior on px { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
                        Behavior on color { ColorAnimation { duration: Glyph.t } }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: ov.host.sel = it.index
                    onClicked: { ov.host.sel = it.index; ov.host.accept(); }
                }
            }
        }
    }

    Item {
        x: ov.width - ov.s(200) - ov.s(460)
        anchors.verticalCenter: parent.verticalCenter
        width: ov.s(460)
        height: width
        Ring { anchors.fill: parent; n: 60; dot: Math.max(4, ov.s(10)); f: ov.host ? ov.host.uptime / (6 * 3600) : 0 }
        Column {
            anchors.centerIn: parent
            Lb { anchors.horizontalCenter: parent.horizontalCenter; u: ov.u; text: "uptime" }
            Num {
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: lead + ov.s(10)
                bottomPadding: lead + ov.s(10)
                text: ov.host ? Math.floor(ov.host.uptime / 3600) + ":" + String(Math.floor(ov.host.uptime / 60) % 60).padStart(2, "0") : ""
                px: 110 * ov.u
            }
            Lb { anchors.horizontalCenter: parent.horizontalCenter; u: ov.u; text: (ov.host ? ov.host.windows : 0) + " window" + (ov.host && ov.host.windows === 1 ? "" : "s") + " open" }
        }
    }

    Row {
        x: ov.s(240)
        anchors { bottom: parent.bottom; bottomMargin: ov.s(70) }
        spacing: ov.s(34)
        Lb { u: ov.u; text: "↑↓ select" }
        Lb { u: ov.u; text: "↵ confirm" }
        Lb { u: ov.u; text: "esc cancel" }
    }

    Component.onCompleted: forceActiveFocus()
}
