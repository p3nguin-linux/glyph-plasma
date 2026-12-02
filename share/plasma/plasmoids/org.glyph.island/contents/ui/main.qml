import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// I
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property var win: null
    Loader { id: bk; source: "IslandBackend.qml" }
    Connections {
        target: bk.item
        function onArrived(app, summary, body, icon, crit) { if (root.win) root.win.push(app, summary, body, icon, crit); }
    }
    Component.onCompleted: {
        const c = Qt.createComponent(Qt.resolvedUrl("IslandWindow.qml"));
        if (c.status === Component.Ready) win = c.createObject(root);
        else console.warn("[glyph-island] " + c.errorString());
    }

    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
    compactRepresentation: Item {
        Layout.minimumWidth: 1; Layout.preferredWidth: 1
        Layout.minimumHeight: 1; Layout.preferredHeight: 1
    }
}
