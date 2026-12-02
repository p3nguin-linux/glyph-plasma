import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager

// D
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.ActivityInfo { id: act }

    TaskManager.TasksModel {
        id: tasks
        virtualDesktop: vdi.currentDesktop
        activity: act.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
        filterNotMinimized: false
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        sortMode: TaskManager.TasksModel.SortManual
        separateLaunchers: false
    }
    TaskManager.TasksModel {
        id: flat
        virtualDesktop: vdi.currentDesktop
        activity: act.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
        filterNotMinimized: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    readonly property alias model: tasks
    readonly property int count: tasks.count
    property bool fullscreenActive: false
    property int pinsRev: 0

    // P
    function checkFull() {
        let f = false;
        try {
            for (let i = 0; i < flat.count && !f; i++) {
                const ix = flat.index(i, 0);
                if (flat.data(ix, TaskManager.AbstractTasksModel.IsActive) === true && flat.data(ix, TaskManager.AbstractTasksModel.IsFullScreen) === true) f = true;
            }
        } catch (e) { }
        fullscreenActive = f;
    }
    Connections {
        target: flat
        function onCountChanged() { root.checkFull(); }
        function onDataChanged(topLeft, bottomRight, roles) {
            if (roles && roles.length > 0 && roles.every(r => r === Qt.DisplayRole || r === Qt.DecorationRole)) return;
            root.checkFull();
        }
    }
    Timer { running: true; interval: 1000; repeat: true; onTriggered: root.checkFull() }

    // F
    property bool pinsReady: false
    property int loadTries: 0
    property string lastSaved: ""
    function sq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    Exec { id: io; onResult: (cmd, out) => root.pinsLoaded(cmd, out) }
    function loadPins() { loadTries++; io.run("cat \"$HOME/.config/glyph-dock-pins\" 2>/dev/null; true"); }
    function pinsLoaded(cmd, out) {
        if (cmd.indexOf("cat ") !== 0 || pinsReady) return;
        const l = out.split("\n").map(x => x.trim()).filter(x => x.length > 0);
        lastSaved = l.join("\n");
        tasks.launcherList = l;
        pinsReady = true;
        pinsRev++;
    }
    Timer {
        interval: 2500
        repeat: true
        running: !root.pinsReady && root.loadTries < 8
        onTriggered: root.loadPins()
    }
    function pinList() {
        const out = [], seen = {};
        const l = tasks.launcherList;
        const add = (u) => {
            if (!u) return;
            const p = tasks.launcherPosition(u);
            const key = p >= 0 ? "p" + p : "u" + u;
            if (seen[key]) return;
            seen[key] = true;
            out.push(String(p >= 0 && l[p] ? l[p] : u));
        };
        for (let i = 0; i < tasks.count; i++) {
            const u = url(i);
            if (u && tasks.launcherPosition(u) !== -1) add(u);
        }
        for (let i = 0; i < l.length; i++) add(l[i]);
        return out;
    }
    function savePins() { if (pinsReady) saveTimer.restart(); }
    Timer { id: saveTimer; interval: 400; onTriggered: root.writePins() }
    function writePins() {
        if (!pinsReady) return;
        const l = pinList();
        const text = l.join("\n");
        if (text === lastSaved) return;
        lastSaved = text;
        io.run("mkdir -p \"$HOME/.config\"; f=\"$HOME/.config/glyph-dock-pins\"; t=\"$f.tmp$$\"; printf '%s\\n' "
               + (l.length ? l.map(sq).join(" ") : "''") + " > \"$t\" && mv -f \"$t\" \"$f\"  # " + Date.now());
    }
    Connections {
        target: tasks
        function onLauncherListChanged() { root.pinsRev++; root.savePins(); }
    }
    Component.onDestruction: if (saveTimer.running) { saveTimer.stop(); root.writePins(); }

    Component.onCompleted: {
        checkFull();
        loadPins();
        const c = Qt.createComponent(Qt.resolvedUrl("DockWindow.qml"));
        if (c.status === Component.Ready) c.createObject(root, { host: root });
        else console.warn("[glyph-dock] " + c.errorString());
    }

    // A
    function ix(i) { return tasks.makeModelIndex(i); }
    function isLauncher(i) { return tasks.data(ix(i), TaskManager.AbstractTasksModel.IsLauncher) === true; }
    function activate(i) { if (isLauncher(i)) tasks.requestNewInstance(ix(i)); else tasks.requestActivate(ix(i)); }
    function close(i) { if (isLauncher(i)) tasks.requestNewInstance(ix(i)); else tasks.requestClose(ix(i)); }
    function url(i) { return tasks.data(ix(i), TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon); }
    function isPinned(i) {
        if (isLauncher(i)) return true;
        const u = url(i);
        return !!u && tasks.launcherPosition(u) !== -1;
    }
    function togglePin(i) {
        const u = url(i);
        if (!u) return;
        if (isPinned(i)) tasks.requestRemoveLauncher(u); else tasks.requestAddLauncher(u);
    }
    function move(from, to) { if (from !== to) tasks.move(from, to); }

    compactRepresentation: Item {
        Layout.minimumWidth: 1
        Layout.preferredWidth: 1
        Layout.minimumHeight: 1
        Layout.preferredHeight: 1
    }
    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
}
