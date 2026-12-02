import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// C
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: Qt.formatDate(now, "dddd d MMMM yyyy")
    toolTipSubText: Qt.formatTime(now, "HH:mm")

    readonly property var cfg: Plasmoid.configuration
    property date now: new Date()
    Timer {
        interval: 2000; running: true; repeat: true
        onTriggered: { const n = new Date(); if (n.getMinutes() !== root.now.getMinutes() || n.getDate() !== root.now.getDate()) root.now = n; }
    }
    readonly property string hh: Qt.formatTime(now, cfg.clock24 ? "HH" : "h")
    readonly property string mm: Qt.formatTime(now, "mm")

    // P
    compactRepresentation: Item {
        id: c

        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        Num { id: probe; visible: false; text: "88"; px: 100 }
        readonly property real fit: vertical ? (c.width - 6) / Math.max(1, probe.implicitWidth) * 100
                                             : (c.height - 6) / Math.max(1, probe.implicitHeight) * 100
        readonly property real sc: Math.max(0.5, Math.min(2, Math.min(Screen.width / 1920, Screen.height / 1080)))
        readonly property int size: Math.max(20, Math.round(30 * sc / 10) * 10)

        Layout.minimumWidth: vertical ? Math.round(36 * sc) : row.implicitWidth + 12
        Layout.preferredWidth: Layout.minimumWidth
        Layout.minimumHeight: vertical ? col.implicitHeight + 24 : 36
        Layout.preferredHeight: Layout.minimumHeight

        Column {
            id: col
            visible: c.vertical
            anchors.centerIn: parent
            spacing: 4
            Num { anchors.horizontalCenter: parent.horizontalCenter; text: root.hh; px: c.size }
            Num { anchors.horizontalCenter: parent.horizontalCenter; text: root.mm; px: c.size }
            Lb {
                visible: root.cfg.showDate
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 8
                width: c.width - 10
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 6
                px: Math.max(7, Math.round(10 * c.sc))
                text: Qt.locale("en_US").toString(root.now, "ddd d")
                color: Glyph.grey
            }
        }
        Row {
            id: row
            visible: !c.vertical
            anchors.centerIn: parent
            spacing: 2
            Num { text: root.hh; px: c.size }
            Num { text: ":"; px: c.size }
            Num { text: root.mm; px: c.size }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.expanded = !root.expanded }
    }

    // C
    fullRepresentation: Item {
        id: cal

        Layout.minimumWidth: 320
        Layout.preferredWidth: 320
        Layout.minimumHeight: 380
        Layout.preferredHeight: 380

        property date month: new Date(root.now.getFullYear(), root.now.getMonth(), 1)
        readonly property int first: Qt.locale().firstDayOfWeek % 7
        readonly property int offset: (month.getDay() - first + 7) % 7
        readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
        function shift(n) { month = new Date(month.getFullYear(), month.getMonth() + n, 1); }
        Connections {
            target: root
            function onExpandedChanged() { if (root.expanded) cal.month = new Date(root.now.getFullYear(), root.now.getMonth(), 1); }
        }

        Column {
            anchors { fill: parent; margins: 12 }
            spacing: 14

            Item {
                width: parent.width
                height: 34
                Lb { anchors.verticalCenter: parent.verticalCenter; px: 14; text: Qt.locale().monthName(cal.month.getMonth()) + " " + cal.month.getFullYear(); color: Glyph.fg }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Repeater {
                        model: [{ t: "‹", d: -1 }, { t: "›", d: 1 }]
                        Rectangle {
                            required property var modelData
                            width: 34
                            height: 34
                            radius: 17
                            color: ma.containsMouse ? Glyph.s3 : Glyph.s2
                            Text { anchors.centerIn: parent; text: parent.modelData.t; color: Glyph.fg; renderType: Text.NativeRendering; font { family: Glyph.ui; pixelSize: 18 } }
                            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift(parent.modelData.d) }
                        }
                    }
                }
            }
            Row {
                Repeater {
                    model: 7
                    Lb {
                        required property int index
                        width: (cal.width - 24) / 7
                        horizontalAlignment: Text.AlignHCenter
                        px: 11
                        text: Qt.locale().dayName((cal.first + index) % 7, Locale.NarrowFormat)
                    }
                }
            }
            Grid {
                columns: 7
                Repeater {
                    model: 42
                    Item {
                        id: cell
                        required property int index
                        readonly property int day: index - cal.offset + 1
                        readonly property bool valid: day >= 1 && day <= cal.days
                        readonly property bool today: valid && day === root.now.getDate() && cal.month.getMonth() === root.now.getMonth() && cal.month.getFullYear() === root.now.getFullYear()
                        width: (cal.width - 24) / 7
                        height: 40
                        Rectangle { anchors.centerIn: parent; width: 34; height: 34; radius: 17; color: Glyph.fg; visible: cell.today }
                        Text {
                            anchors.centerIn: parent
                            visible: cell.valid
                            renderType: Text.NativeRendering
                            text: cell.day
                            font { family: Glyph.mono; pixelSize: 14 }
                            color: cell.today ? Glyph.ink : Glyph.fg
                        }
                    }
                }
            }
        }
    }
}
