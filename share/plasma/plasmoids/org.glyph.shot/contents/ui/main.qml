import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// S
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property var win: null
    property bool shown: false
    property string pending: ""
    Exec { id: io }

    function open() {
        if (!win) {
            const c = Qt.createComponent(Qt.resolvedUrl("ShotWindow.qml"));
            if (c.status !== Component.Ready) { console.warn("[glyph-shot] " + c.errorString()); return; }
            win = c.createObject(root, { host: root });
        }
        shown = true;
        win.present();
    }
    function close() { shown = false; if (win) win.dismiss(); }

    function capture(mode, delay) {
        const flag = ["-r", "-a", "-m", "-R region"][mode];
        pending = "d=\"$HOME/Pictures/Screenshots\"; mkdir -p \"$d\"; "
                + "f=\"$d/glyph-$(date +%Y%m%d-%H%M%S)." + (mode === 3 ? "webm" : "png") + "\"; "
                + "spectacle -b " + (mode === 3 ? "" : "-c ") + "-o \"$f\" " + (delay > 0 && mode !== 3 ? "-d " + (delay * 1000) + " " : "") + flag;
        close();
        go.restart();
    }
    Timer { id: go; interval: 350; onTriggered: io.run(root.pending) }

    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
    onExpandedChanged: if (expanded) { expanded = false; if (shown) close(); else open(); }

    compactRepresentation: Item {
        Layout.minimumWidth: 1; Layout.preferredWidth: 1
        Layout.minimumHeight: 1; Layout.preferredHeight: 1
    }
}
