import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager

// P
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property string qd: "Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus); "
    readonly property var items: [
        { label: "LOCK",      cmd: "loginctl lock-session" },
        { label: "SLEEP",     cmd: "systemctl suspend" },
        { label: "SHUT DOWN", cmd: qd + "$Q org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndShutdown || systemctl poweroff" },
        { label: "REBOOT",    cmd: qd + "$Q org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndReboot || systemctl reboot" },
        { label: "LOG OUT",   cmd: qd + "$Q org.kde.Shutdown /Shutdown org.kde.Shutdown.logout" }
    ]

    property int sel: 2
    property real uptime: 0
    property var win: null
    property bool shown: false
    readonly property int windows: tasks.count

    TaskManager.TasksModel { id: tasks; groupMode: TaskManager.TasksModel.GroupDisabled; filterByVirtualDesktop: false; filterByActivity: false }
    Exec { id: up; onResult: (cmd, out) => root.uptime = parseFloat(out) || 0 }
    Exec { id: run }

    function ensureWin() {
        if (win) return true;
        const kinds = ["OverlayWindow.qml", "OverlayDialog.qml"];
        for (let i = 0; i < kinds.length; i++) {
            const c = Qt.createComponent(Qt.resolvedUrl(kinds[i]));
            if (c.status === Component.Ready) {
                const o = c.createObject(root, { host: root });
                if (o) { win = o; return true; }
            }
            console.warn("[glyph-power] " + kinds[i] + ": " + c.errorString());
        }
        return false;
    }
    function open() {
        sel = 2;
        up.run("cut -d' ' -f1 /proc/uptime");
        if (!ensureWin()) {
            run.run(qd + "$Q org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptAll");
            return;
        }
        shown = true;
        win.present();
    }
    function close() {
        shown = false;
        if (win) win.dismiss();
    }
    function accept() {
        if (!shown) return;
        const cmd = items[sel].cmd;
        close();
        run.run(cmd);
    }
    function step(d) { sel = (sel + d + items.length) % items.length; }

    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
    onExpandedChanged: if (expanded) {
        expanded = false;
        if (shown) close(); else open();
    }

    // B
    compactRepresentation: Item {
        id: btn
        readonly property real sc: Math.max(0.5, Math.min(2, Math.min(Screen.width / 1920, Screen.height / 1080)))
        Layout.minimumHeight: Math.round(40 * sc)
        Layout.preferredHeight: Layout.minimumHeight
        Layout.minimumWidth: Math.round(36 * sc)
        Layout.preferredWidth: Layout.minimumWidth

        Text {
            x: Math.round((parent.width - width) / 2)
            y: Math.round((parent.height - height) / 2)
            text: "\u{F0425}"
            color: ma.containsMouse ? Glyph.fg : Glyph.grey
            renderType: Text.NativeRendering
            font { family: Glyph.nfFamily; pixelSize: Math.max(14, Math.round(22 * btn.sc)) }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open()
        }
    }
}
