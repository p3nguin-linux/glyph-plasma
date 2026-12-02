import QtQuick
import QtQml
import org.kde.notificationmanager as NM

// L
Item {
    id: b
    visible: false

    signal arrived(string app, string summary, string body, string icon, bool crit)

    property bool ready: false
    Timer { running: true; interval: 2500; onTriggered: b.ready = true }

    NM.Settings { id: cfg }
    readonly property bool dnd: { const d = cfg.notificationInhibitedUntil; return d instanceof Date && !isNaN(d.getTime()) && d.getTime() > Date.now(); }

    NM.Notifications { id: m; limit: 20; showExpired: false; showDismissed: false; showJobs: false; groupMode: NM.Notifications.GroupDisabled }

    Instantiator {
        model: m
        delegate: QtObject {
            required property var model
            Component.onCompleted: {
                if (!b.ready) return;
                const crit = model.urgency === 2;
                if (b.dnd && !crit) return;
                b.arrived(model.applicationName || "", model.summary || "", String(model.body || "").replace(/<[^>]*>/g, ""),
                          model.applicationIconName || model.iconName || "", crit);
            }
        }
    }
}
