import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

// L
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: true
    Plasmoid.status: PlasmaCore.Types.ActiveStatus

    // E
    property var apps: []
    property var uses: ({})
    property int mode: 0
    property int sel: 0
    property string query: ""
    readonly property var modes: ["apps", "run", "windows", "calc"]
    readonly property string codeDir: decodeURIComponent(Qt.resolvedUrl("../code/").toString().replace("file://", ""))

    Calc { id: calc }
    Exec {
        id: appsExec
        onResult: (cmd, out) => {
            const list = [];
            for (const line of out.split("\n")) {
                const f = line.split("\t");
                if (f.length < 5 || !f[1]) continue;
                list.push({ id: f[0], name: f[1], icon: f[2], extra: (f[0] + " " + f[1] + " " + f[3]).toLowerCase(), path: f[4] });
            }
            list.sort((a, b) => a.name.localeCompare(b.name));
            root.apps = list;
        }
    }
    Exec { id: runExec }
    TextEdit { id: clip; visible: false }

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: false
        filterByActivity: false
    }

    function loadApps() { appsExec.run("sh '" + codeDir + "apps.sh'"); }
    function sq(v) { return "'" + String(v).replace(/'/g, "'\\''") + "'"; }
    function openApp(a) { runExec.run("sh " + sq(codeDir + "launch.sh") + " " + sq(a.path)); }
    function runCmd(c) { runExec.run("setsid -f sh -c " + sq(c) + " >/dev/null 2>&1 &"); }

    Component.onCompleted: {
        try { uses = JSON.parse(Plasmoid.configuration.uses || "{}"); } catch (e) { uses = ({}); }
        loadApps();
    }

    // L
    function windows() {
        const out = [];
        for (let i = 0; i < tasks.count; i++) {
            const idx = tasks.index(i, 0);
            const name = String(tasks.data(idx, Qt.DisplayRole));
            out.push({ name: name, icon: tasks.data(idx, Qt.DecorationRole), extra: name.toLowerCase(), run: () => tasks.requestActivate(idx) });
        }
        return out;
    }
    function score(s, q) {
        const l = s.toLowerCase();
        const at = l.indexOf(q);
        if (at >= 0) return (at === 0 ? 100 : 50) - at;
        let i = 0;
        for (const c of q) {
            i = l.indexOf(c, i);
            if (i < 0) return -1;
            i++;
        }
        return 10;
    }
    function filter(src, q) {
        const out = [];
        for (const it of src) {
            let sc = score(it.name, q);
            if (sc < 0 && it.extra.indexOf(q) >= 0) sc = 1;
            if (sc >= 0) out.push({ it: it, sc: sc });
        }
        out.sort((a, b) => b.sc - a.sc || (uses[b.it.id] ?? 0) - (uses[a.it.id] ?? 0));
        return out.map(x => x.it);
    }
    function withRun(a) { return Object.assign({}, a, { run: () => openApp(a) }); }

    readonly property string q: query.trim().toLowerCase()
    property var winList: []
    readonly property var recent: mode === 0 && !q
        ? apps.filter(a => uses[a.id]).sort((a, b) => uses[b.id] - uses[a.id]).slice(0, 6).map(withRun) : []
    readonly property var list: {
        if (mode === 1) return q ? [{ name: query, icon: "utilities-terminal", extra: "", run: () => runCmd(query) }] : [];
        if (mode === 3) return [];
        if (mode === 2) return filter(winList, q);
        return (q ? filter(apps, q) : apps).map(withRun);
    }
    readonly property var flat: recent.concat(list)
    readonly property string calcOut: mode === 3 ? calc.evaluate(query) : ""

    function move(dr, dc) {
        const n = flat.length, rc = recent.length;
        if (!n) return;
        if (dc) { sel = (sel + dc + n) % n; return; }
        if (dr > 0) {
            if (sel < rc) sel = Math.min(rc + sel, n - 1);
            else sel = Math.min(sel + 6, n - 1);
        } else {
            if (sel >= rc && sel - rc < 6 && rc > 0) sel = Math.min(sel - rc, rc - 1);
            else sel = Math.max(sel - 6, 0);
        }
    }
    function launch() {
        if (mode === 3) {
            if (calcOut) { clip.text = calcOut; clip.selectAll(); clip.copy(); }
            expanded = false;
            return;
        }
        const it = flat[sel];
        if (!it) return;
        pending = it;
        expanded = false;
        fire.restart();
    }
    property var pending: null
    Timer { id: fire; interval: 120; onTriggered: root.fireNow() }
    function fireNow() {
        const it = pending;
        pending = null;
        if (!it) return;
        try {
            if (it.id) {
                const u = Object.assign({}, uses, { [it.id]: (uses[it.id] ?? 0) + 1 });
                uses = u;
                Plasmoid.configuration.uses = JSON.stringify(u);
            }
        } catch (e) { console.warn("[glyph-launcher] uses: " + e); }
        try { it.run(); } catch (e) { console.warn("[glyph-launcher] run: " + e); }
    }

    // M
    compactRepresentation: Item {
        id: mark
        readonly property real sc: Math.max(0.5, Math.min(2, Math.min(Screen.width / 1920, Screen.height / 1080)))
        readonly property int d: Math.max(20, Math.round(34 * sc / 2) * 2)

        Layout.minimumHeight: Math.round(70 * sc)
        Layout.preferredHeight: Layout.minimumHeight
        Layout.minimumWidth: Math.round(36 * sc)

        Item {
            x: Math.round((parent.width - width) / 2)
            y: Math.round((parent.height - height) / 2)
            width: mark.d
            height: mark.d
            Ring { anchors.fill: parent; n: 16; dot: Math.max(2, Math.round(3 * mark.sc)) }
            Rectangle {
                anchors.centerIn: parent
                width: Math.max(4, Math.round(9 * mark.sc / 2) * 2)
                height: width
                radius: width / 2
                color: Glyph.fg
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    // L
    fullRepresentation: Item {
        id: panel

        Layout.minimumWidth: 640
        Layout.preferredWidth: 640
        Layout.minimumHeight: 700
        Layout.preferredHeight: 700

        function reset() {
            input.text = "";
            root.mode = 0;
            root.sel = 0;
            root.winList = root.windows();
            if (!root.apps.length) root.loadApps();
            grid.positionViewAtBeginning();
            input.forceActiveFocus();
        }
        Component.onCompleted: reset()
        Connections {
            target: root
            function onExpandedChanged() { if (root.expanded) panel.reset(); }
        }

        function key(e) {
            if (e.key === Qt.Key_Escape) root.expanded = false;
            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
                root.mode = (root.mode + (e.key === Qt.Key_Backtab ? 3 : 1)) % 4;
                root.sel = 0;
                if (root.mode === 2) root.winList = root.windows();
            }
            else if (e.key === Qt.Key_Down) root.move(1, 0);
            else if (e.key === Qt.Key_Up) root.move(-1, 0);
            else if (e.key === Qt.Key_Left && !input.text) root.move(0, -1);
            else if (e.key === Qt.Key_Right && !input.text) root.move(0, 1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.launch();
            else return;
            e.accepted = true;
        }

        Rectangle {
            id: bar
            x: 8
            y: 8
            width: parent.width - 16
            height: 56
            radius: 28
            color: Glyph.s2

            Kirigami.Icon {
                id: lens
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                source: "edit-find-symbolic"
                isMask: true
                color: Glyph.grey
            }
            TextInput {
                id: input
                anchors { left: lens.right; leftMargin: 12; right: chips.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                clip: true
                renderType: Text.NativeRendering
                color: Glyph.fg
                selectionColor: Glyph.fg
                selectedTextColor: Glyph.ink
                font { family: Glyph.ui; pixelSize: 19 }
                cursorDelegate: Rectangle { width: 2; color: Glyph.red }
                onTextChanged: { root.query = text; root.sel = 0; grid.positionViewAtBeginning(); }
                Keys.onPressed: e => panel.key(e)
                Text {
                    visible: !input.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: ["Search apps, files, commands", "Run a command", "Search windows", "Calculate"][root.mode]
                    font: input.font
                    renderType: Text.NativeRendering
                    color: Glyph.mute
                }
            }
            Row {
                id: chips
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 2
                Repeater {
                    model: root.modes
                    Rectangle {
                        required property string modelData
                        required property int index
                        readonly property bool on: root.mode === index
                        width: chipText.implicitWidth + 28
                        height: 40
                        radius: 20
                        color: on ? Glyph.fg : "transparent"
                        Lb {
                            id: chipText
                            anchors.centerIn: parent
                            px: 11
                            text: modelData
                            color: parent.on ? Glyph.ink : Glyph.grey
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.mode = index; root.sel = 0; if (index === 2) root.winList = root.windows(); input.forceActiveFocus(); }
                        }
                    }
                }
            }
        }

        Item {
            visible: root.mode === 3
            anchors { left: parent.left; right: parent.right; top: bar.bottom; bottom: parent.bottom; margins: 24 }
            Column {
                anchors.centerIn: parent
                spacing: 18
                Lb { anchors.horizontalCenter: parent.horizontalCenter; text: root.query || "…" ; px: 13 }
                Num {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.calcOut || "—"
                    px: root.calcOut.length > 9 ? 60 : 110
                    color: root.calcOut ? Glyph.fg : Glyph.mute
                }
                Lb { anchors.horizontalCenter: parent.horizontalCenter; text: root.calcOut ? "↵ copy" : "type an expression" }
            }
        }

        Lb {
            visible: root.mode === 1 && !root.q
            anchors { top: bar.bottom; topMargin: 40; horizontalCenter: parent.horizontalCenter }
            text: "type a command · ↵ run"
        }

        GridView {
            id: grid
            visible: root.mode !== 3
            anchors { left: parent.left; right: parent.right; top: bar.bottom; bottom: parent.bottom; topMargin: 8; leftMargin: 8; rightMargin: 8 }
            clip: true
            cellWidth: 96
            cellHeight: 108
            boundsBehavior: Flickable.StopAtBounds
            model: root.list

            header: Item {
                width: grid.width
                height: (root.recent.length ? 24 + 108 + 8 : 0) + 30
                Lb {
                    visible: root.recent.length > 0
                    x: 4; y: 8
                    text: "recent"
                }
                Row {
                    visible: root.recent.length > 0
                    x: 0; y: 28
                    Repeater {
                        model: root.recent
                        Cell { required property var modelData; required property int index; it: modelData; k: index }
                    }
                }
                Lb {
                    x: 4
                    y: (root.recent.length ? 24 + 108 + 8 : 0) + 8
                    text: root.mode === 0 ? (root.q ? "results" : "all apps") + " · " + root.list.length : root.modes[root.mode] + " · " + root.list.length
                }
            }

            delegate: Cell { required property var modelData; required property int index; it: modelData; k: root.recent.length + index }

            Connections {
                target: root
                function onSelChanged() {
                    const j = root.sel - root.recent.length;
                    if (j >= 0) grid.positionViewAtIndex(j, GridView.Contain);
                    else grid.positionViewAtBeginning();
                }
            }
        }

        Column {
            visible: root.mode === 0 && !root.q
            anchors { right: parent.right; rightMargin: 2; verticalCenter: grid.verticalCenter }
            Repeater {
                model: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
                Text {
                    required property string modelData
                    width: 14
                    height: 17
                    horizontalAlignment: Text.AlignHCenter
                    renderType: Text.NativeRendering
                    text: modelData
                    font { family: Glyph.mono; pixelSize: 10 }
                    color: Glyph.grey
                    MouseArea {
                        anchors { fill: parent; margins: -2 }
                        onClicked: {
                            const L = parent.modelData;
                            const i = root.list.findIndex(a => a.name.toUpperCase() >= L);
                            if (i >= 0) { grid.positionViewAtIndex(i, GridView.Beginning); root.sel = root.recent.length + i; }
                        }
                    }
                }
            }
        }

        Lb {
            visible: root.mode !== 3
            anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 4 }
            px: 10
            text: "tab mode · ↑↓ select · ↵ open"
            opacity: 0.6
        }
    }

    // C
    component Cell: Item {
        id: cell
        property var it
        property int k
        readonly property bool on: root.sel === k
        width: 96
        height: 108

        Rectangle {
            id: circ
            anchors.horizontalCenter: parent.horizontalCenter
            y: 4
            width: 64
            height: 64
            radius: 32
            color: cell.on ? Glyph.fg : Glyph.s2
            Behavior on color { ColorAnimation { duration: 120 } }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 36
                height: 36
                source: cell.it.icon || "application-x-executable"
                layer.enabled: !cell.on
                layer.effect: Dm { step: 3 }
            }
        }
        Text {
            x: 4
            y: 76
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            renderType: Text.NativeRendering
            text: cell.it.name
            font { family: Glyph.ui; pixelSize: 12 }
            color: cell.on ? Glyph.fg : Glyph.grey
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: root.sel = cell.k
            onClicked: { root.sel = cell.k; root.launch(); }
        }
    }
}
