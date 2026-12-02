import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// C
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property var win: null
    property bool shown: false
    property var items: []
    readonly property string script: "sh '" + Qt.resolvedUrl("../code/clip.sh").toString().replace("file://", "") + "' "
    function sq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }

    Exec { id: io; onResult: (cmd, out) => { if (cmd.indexOf(" list") > 0) root.items = out.length ? out.split("\u001e").filter(x => x.length > 0) : []; } }

    function open() {
        if (!win) {
            const c = Qt.createComponent(Qt.resolvedUrl("ClipWindow.qml"));
            if (c.status !== Component.Ready) { console.warn("[glyph-clip] " + c.errorString()); return; }
            win = c.createObject(root, { host: root });
        }
        io.run(script + "list");
        shown = true;
        win.present();
    }
    function close() { shown = false; if (win) win.dismiss(); }
    function copy(t) { close(); io.run(script + "copy " + sq(t)); }
    function clearAll() { io.run(script + "clear"); items = []; }

    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
    onExpandedChanged: if (expanded) { expanded = false; if (shown) close(); else open(); }

    compactRepresentation: Item {
        Layout.minimumWidth: 1; Layout.preferredWidth: 1
        Layout.minimumHeight: 1; Layout.preferredHeight: 1
    }
}
