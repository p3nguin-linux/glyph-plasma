import QtQuick
import QtQuick.Effects
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// A
PlasmaCore.Dialog {
    id: root

    objectName: "popupWindow"
    title: "Glyph OSD"
    flags: Qt.WindowDoesNotAcceptFocus | Qt.ToolTip
    location: PlasmaCore.Types.Floating
    type: PlasmaCore.Dialog.OnScreenDisplay
    outputOnly: true
    backgroundHints: PlasmaCore.Types.NoBackground
    visible: false

    property var timeout: 2000
    property var osdValue: 0
    property var osdMaxValue: 100
    property string icon: ""
    property string label: ""
    property bool showingProgress: false

    Timer {
        id: hide
        interval: Math.max(1200, Number(root.timeout) || 2000)
        onTriggered: root.visible = false
    }
    onVisibleChanged: if (visible) hide.restart()
    onOsdValueChanged: if (visible) hide.restart()
    onIconChanged: if (visible) hide.restart()

    mainItem: Item {
        id: box

        readonly property real u: Math.max(0.7, Math.min(1.25, Screen.height / 1080))
        function s(v) { return Math.round(v * u); }

        width: s(500)
        height: s(78)

        readonly property real maxv: Math.max(1, Number(root.osdMaxValue) || 100)
        readonly property real f: root.showingProgress ? Math.max(0, Math.min(1, Number(root.osdValue) / maxv)) : 0
        readonly property bool muted: root.icon.indexOf("muted") >= 0 || (root.showingProgress && Number(root.osdValue) === 0)
        readonly property int n: 20
        readonly property int lit: Math.round(f * n)
        readonly property string symbolic: root.icon === "" ? "" : (root.icon.indexOf("-symbolic") >= 0 ? root.icon : root.icon + "-symbolic")

        opacity: root.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }

        Rectangle {
            id: pill
            anchors { fill: parent; margins: box.s(10) }
            radius: height / 2
            color: Glyph.s1
            border { width: 1; color: Glyph.s2 }

            Kirigami.Icon {
                id: ico
                x: box.s(22)
                anchors.verticalCenter: parent.verticalCenter
                width: box.s(24)
                height: width
                source: box.symbolic
                fallback: root.icon
                isMask: true
                color: box.muted ? Glyph.red : Glyph.fg
            }

            Item {
                id: strip
                visible: root.showingProgress
                x: ico.x + ico.width + box.s(16)
                anchors.verticalCenter: parent.verticalCenter
                width: numBox.x - x - box.s(16)
                height: box.s(18)
                readonly property real seg: (width - (box.n - 1) * gap) / box.n
                readonly property real gap: box.s(4)

                Row {
                    spacing: strip.gap
                    Repeater {
                        model: box.n
                        Rectangle { width: strip.seg; height: strip.height; radius: box.s(2); color: Glyph.s3 }
                    }
                }
                Item {
                    anchors.fill: parent
                    layer.enabled: box.lit > 0
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: Glyph.fade(Glyph.fg, 0.6)
                        shadowBlur: 0.9
                        shadowScale: 1.0
                    }
                    Row {
                        spacing: strip.gap
                        Repeater {
                            model: box.n
                            Rectangle {
                                required property int index
                                width: strip.seg
                                height: strip.height
                                radius: box.s(2)
                                color: index < box.lit ? (box.muted ? Glyph.red : Glyph.fg) : "transparent"
                            }
                        }
                    }
                }
            }

            Item {
                id: numBox
                x: parent.width - width - box.s(22)
                anchors.verticalCenter: parent.verticalCenter
                width: box.s(56)
                height: box.s(34)
                Num {
                    visible: root.showingProgress
                    anchors.centerIn: parent
                    width: parent.width
                    fit: true
                    horizontalAlignment: Text.AlignRight
                    px: 30
                    text: Math.round(Number(root.osdValue))
                    color: box.muted ? Glyph.red : Glyph.fg
                }
            }
            Text {
                visible: !root.showingProgress
                anchors { left: ico.right; leftMargin: box.s(16); right: parent.right; rightMargin: box.s(22); verticalCenter: parent.verticalCenter }
                text: String(root.osdValue)
                elide: Text.ElideRight
                renderType: Text.NativeRendering
                font { family: Glyph.mono; pixelSize: Math.max(11, box.s(14)); capitalization: Font.AllUppercase }
                color: Glyph.fg
            }
        }
    }
}
