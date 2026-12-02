import QtQuick
import QtQuick.Shapes
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

// F
WallpaperItem {
    id: root

    readonly property bool showGrid: root.configuration.Grid !== false
    readonly property bool showOrb: root.configuration.Orb !== false

    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.ActivityInfo { id: act }
    TaskManager.TasksModel {
        id: tasks
        virtualDesktop: vdi.currentDesktop
        activity: act.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
        filterMinimized: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    property bool covered: false
    function checkCovered() {
        let c = false;
        for (let i = 0; i < tasks.count; ++i) {
            const ix = tasks.index(i, 0);
            if (tasks.data(ix, TaskManager.AbstractTasksModel.IsFullScreen) === true
                || tasks.data(ix, TaskManager.AbstractTasksModel.IsMaximized) === true) { c = true; break; }
        }
        if (covered !== c) covered = c;
    }
    function relevant(ix, roles) {
        if (!roles || roles.length === 0) return true;
        for (let i = 0; i < roles.length; ++i) if (roles[i] !== Qt.DisplayRole && roles[i] !== Qt.DecorationRole) return true;
        return false;
    }
    Connections {
        target: tasks
        function onCountChanged() { root.checkCovered(); }
        function onDataChanged(topLeft, bottomRight, roles) { if (root.relevant(topLeft, roles)) root.checkCovered(); }
    }
    Timer { running: true; interval: 400; onTriggered: root.checkCovered() }
    readonly property bool empty: !covered

    property real phase: 0
    readonly property real orbOp: Math.round((0.18 + 0.06 * Math.sin(phase * 2 * Math.PI / 8)) * 255) / 255
    Component.onCompleted: console.log("[glyph-wall] cargado, Image=" + root.configuration.Image)
    Connections {
        target: root.configuration
        function onValueChanged(key, value) { console.log("[glyph-wall] config " + key + "=" + value); }
    }
    Timer { running: root.empty && root.showOrb && !wall.opaque; interval: 100; repeat: true; onTriggered: root.phase += 0.1 }

    Rectangle {
        anchors.fill: parent
        color: Glyph.bg

        Item {
            id: stage
            readonly property real s: Math.max(0.1, Math.min(parent.width / 1920, parent.height / 1080))
            width: parent.width / s
            height: parent.height / s
            scale: s
            transformOrigin: Item.TopLeft

            Image {
                visible: root.showGrid && !wall.opaque
                anchors.fill: parent
                fillMode: Image.Tile
                source: "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><circle cx="16" cy="16" r="1.5" fill="#' + Glyph.hex(Glyph.s2) + '"/></svg>')
            }

            Shape {
                visible: root.showOrb && !wall.opaque
                x: stage.width - 720
                y: stage.height - 580
                width: 1100
                height: 1100
                opacity: root.orbOp
                layer.enabled: true
                layer.textureSize: Qt.size(320, 320)
                layer.effect: Dm { step: 14 }

                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: 352; centerY: 330; centerRadius: 730
                        focalX: 352; focalY: 330
                        GradientStop { position: 0; color: Glyph.fg }
                        GradientStop { position: 1; color: Glyph.fade(Glyph.fg, 0) }
                    }
                    PathAngleArc { centerX: 550; centerY: 550; radiusX: 550; radiusY: 550; startAngle: 0; sweepAngle: 360 }
                }
            }
        }

        Wall {
            id: wall
            anchors.fill: parent
            path: root.configuration.Image || ""
            look: root.configuration.Look ?? 0
            pitch: Math.max(3, root.configuration.Pitch ?? 10)
            bright: (root.configuration.Bright ?? 85) / 100
        }
    }
}
