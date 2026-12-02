import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

// P
Window {
    id: win

    title: "Glyph Island"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    color: "transparent"
    visible: stack.count > 0

    readonly property real sc: Math.max(0.6, Math.min(2, Math.min(Screen.width / 1920, Screen.height / 1080)))
    readonly property real k: Math.max(0.95, Math.min(1.5, sc * 1.35))
    readonly property real dpr: Math.max(1, Screen.devicePixelRatio)
    function r(v) { return Math.round(v * k * dpr) / dpr; }
    readonly property int most: 4
    readonly property int cw: r(600)
    width: cw
    height: col.height + r(24)

    ListModel { id: stack }
    property int seq: 0
    function push(app, summary, body, icon, crit) {
        stack.insert(0, { key: ++seq, app: app, summary: summary, body: body, icon: icon, crit: crit, leaving: false });
        for (let i = most; i < stack.count; i++) if (!stack.get(i).leaving) stack.setProperty(i, "leaving", true);
    }
    function dismiss(key) { for (let i = 0; i < stack.count; i++) if (stack.get(i).key === key) { stack.setProperty(i, "leaving", true); return; } }
    function forget(key) { for (let i = 0; i < stack.count; i++) if (stack.get(i).key === key) { stack.remove(i); return; } }

    Column {
        id: col
        y: win.r(8)
        width: win.cw
        HoverHandler { id: hov }

        Repeater {
            model: stack
            Item {
                id: c
                required property int index
                required property int key
                required property string app
                required property string summary
                required property string body
                required property string icon
                required property bool crit
                required property bool leaving

                property real p: 0
                Component.onCompleted: p = Qt.binding(() => leaving ? 0 : 1)
                Behavior on p { NumberAnimation { duration: c.leaving ? 450 : 700 } }
                onPChanged: if (leaving && p <= 0) Qt.callLater(win.forget, key)
                function ph(a, b) { const x = Math.max(0, Math.min(1, (p - a) / (b - a))); return 1 - Math.pow(1 - x, 4); }
                readonly property real drop: ph(0, 0.3)
                readonly property real grow: ph(0.25, 0.8)
                readonly property real full: Math.max(win.r(86), txt.height + win.r(32))
                readonly property real pill: win.r(40)

                width: win.cw
                height: Math.round((pill + (full - pill) * grow + win.r(12)) * drop)
                Timer { running: !c.leaving && !hov.hovered; interval: 4000; onTriggered: win.dismiss(c.key) }

                Rectangle {
                    width: Math.round(win.r(140) + (win.cw - win.r(140)) * c.grow)
                    height: Math.round(c.pill + (c.full - c.pill) * c.grow)
                    x: Math.round((win.cw - width) / 2)
                    y: Math.round(-win.r(24) * (1 - c.drop))
                    opacity: c.drop
                    radius: Math.min(win.r(34), height / 2)
                    color: Glyph.s1
                    border { width: 1; color: c.crit ? Glyph.red : Glyph.fg }

                    Item {
                        x: Math.round((parent.width - width) / 2)
                        y: Math.round((parent.height - height) / 2)
                        width: win.cw
                        height: c.full
                        opacity: c.ph(0.7, 1)

                        Rectangle {
                            id: ic
                            x: win.r(16)
                            y: Math.round((parent.height - height) / 2)
                            width: win.r(54); height: width; radius: width / 2
                            color: Glyph.s2
                            Icon { anchors.centerIn: parent; visible: !img.visible; text: "\u{F009A}"; font.pixelSize: win.r(24) }
                            Kirigami.Icon {
                                id: img
                                anchors.centerIn: parent
                                width: win.r(28); height: width
                                visible: valid
                                source: c.icon
                                layer.enabled: true
                                layer.effect: Dm { step: 2 }
                            }
                        }
                        Column {
                            id: txt
                            x: ic.x + ic.width + win.r(16)
                            y: Math.round((parent.height - height) / 2)
                            width: dot.x - x - win.r(16)
                            Lb { id: appl; width: parent.width; elide: Text.ElideRight; text: (c.app || "app") + " · now"; u: win.k; lineHeightMode: Text.FixedHeight; lineHeight: Math.ceil(fs * 1.3) }
                            Text {
                                width: parent.width
                                topPadding: 2
                                lineHeightMode: Text.FixedHeight
                                lineHeight: Math.ceil(Math.max(15, win.r(17)) * 1.25)
                                elide: Text.ElideRight
                                text: c.summary
                                textFormat: Text.PlainText
                                renderType: Text.NativeRendering
                                font { family: Glyph.ui; pixelSize: Math.max(15, win.r(17)); weight: Font.DemiBold; hintingPreference: Font.PreferFullHinting }
                                color: Glyph.fg
                            }
                            Text {
                                width: parent.width
                                visible: !!c.body
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                lineHeightMode: Text.FixedHeight
                                lineHeight: Math.ceil(Math.max(13, win.r(14)) * 1.3)
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                                renderType: Text.NativeRendering
                                text: c.body
                                font { family: Glyph.ui; pixelSize: Math.max(13, win.r(14)); hintingPreference: Font.PreferFullHinting }
                                color: Glyph.grey
                            }
                        }
                        Rectangle { id: dot; visible: c.index === 0; x: parent.width - win.r(22) - width; y: Math.round((parent.height - height) / 2); width: win.r(12); height: width; radius: width / 2; color: Glyph.red }
                    }
                    TapHandler { onTapped: win.dismiss(c.key) }
                }
            }
        }
    }
}
