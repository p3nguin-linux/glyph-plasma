import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager

// W
PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    TaskManager.VirtualDesktopInfo { id: vdi }
    Exec { id: sh }

    readonly property int count: vdi.desktopIds && vdi.desktopIds.length > 0 ? vdi.desktopIds.length : 6
    property int picked: -1
    readonly property int viaInfo: vdi.desktopIds ? vdi.desktopIds.indexOf(vdi.currentDesktop) : -1
    readonly property int current: viaInfo >= 0 ? viaInfo : Math.max(0, picked)

    function go(i) {
        i = Math.max(0, Math.min(count - 1, i));
        picked = i;
        sh.run("Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus); $Q org.kde.KWin /KWin org.kde.KWin.setCurrentDesktop " + (i + 1));
        if (vdi.desktopIds && vdi.desktopIds.length > i) vdi.requestActivate(vdi.desktopIds[i]);
    }

    fullRepresentation: Item {
        id: view

        readonly property real sc: Math.max(0.5, Math.min(2, Math.min(Screen.width / 1920, Screen.height / 1080)))
        readonly property int gapPx: Math.max(4, Math.round(8 * sc))
        readonly property int dp: Math.max(4, Math.round(8 * sc))
        readonly property int pp: Math.max(14, Math.round(28 * sc))
        readonly property real span: Math.max(0, root.count - 1) * (dp + gapPx) + (pp + gapPx) + 12

        Layout.minimumWidth: root.vertical ? Math.round(24 * sc) : span
        Layout.preferredWidth: Layout.minimumWidth
        Layout.minimumHeight: root.vertical ? span : Math.round(24 * sc)
        Layout.preferredHeight: Layout.minimumHeight

        WheelHandler {
            onWheel: e => root.go(root.current + (e.angleDelta.y > 0 ? -1 : 1))
        }

        Grid {
            anchors.top: root.vertical ? parent.top : undefined
            anchors.topMargin: root.vertical ? 6 : 0
            anchors.left: root.vertical ? undefined : parent.left
            anchors.leftMargin: root.vertical ? 0 : 6
            anchors.horizontalCenter: root.vertical ? parent.horizontalCenter : undefined
            anchors.verticalCenter: root.vertical ? undefined : parent.verticalCenter
            spacing: 0
            flow: root.vertical ? Grid.TopToBottom : Grid.LeftToRight
            rows: root.vertical ? root.count : 1
            columns: root.vertical ? 1 : root.count
            Repeater {
                model: root.count
                Item {
                    id: slot
                    required property int index
                    readonly property bool on: root.current === index
                    width: root.vertical ? Math.round(24 * view.sc) : (on ? view.pp : view.dp) + view.gapPx
                    height: root.vertical ? (on ? view.pp : view.dp) + view.gapPx : Math.round(24 * view.sc)
                    Rectangle {
                        anchors.centerIn: parent
                        width: root.vertical ? view.dp : (slot.on ? view.pp : view.dp)
                        height: root.vertical ? (slot.on ? view.pp : view.dp) : view.dp
                        radius: view.dp / 2
                        color: slot.on ? Glyph.fg : Glyph.s3
                        Behavior on width { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
                        Behavior on height { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
                        Behavior on color { ColorAnimation { duration: Glyph.t } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.go(slot.index)
                    }
                }
            }
        }
    }
}
