import QtQuick
import org.kde.notificationmanager as NM

// N
Item {
    id: nb
    visible: false
    readonly property var model: hist
    readonly property bool dnd: { const d = cfg.notificationInhibitedUntil; return d instanceof Date && !isNaN(d.getTime()) && d.getTime() > Date.now(); }
    function toggleDnd() { cfg.notificationInhibitedUntil = nb.dnd ? undefined : new Date(2999, 0, 1); cfg.save(); }
    function clearAll() { hist.clear(NM.Notifications.ClearExpired); }
    function remove(row) { try { hist.close(hist.index(row, 0)); } catch (e) { } }

    NM.Settings { id: cfg }
    NM.Notifications { id: hist; limit: 30; showExpired: true; showDismissed: true; showJobs: false; groupMode: NM.Notifications.GroupDisabled }
}
