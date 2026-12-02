import QtQuick
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore

// V
PlasmaCore.Dialog {
    id: dlg
    property var host
    visible: false
    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Types.NoBackground
    flags: Qt.WindowStaysOnTopHint

    function present() { x = 0; y = 0; visible = true; }
    function dismiss() { visible = false; }

    mainItem: Overlay { width: Screen.width; height: Screen.height; host: dlg.host }
}
