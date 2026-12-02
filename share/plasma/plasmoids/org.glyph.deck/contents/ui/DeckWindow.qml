import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

// V
Window {
    id: deck

    property var host
    title: "Glyph Deck"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | (editing ? 0 : Qt.WindowDoesNotAcceptFocus)
    property bool editing: false
    onEditingChanged: if (editing) requestActivate()
    color: "transparent"
    visible: host && !host.fullscreenActive

    property bool forced: false
    property bool want: hov.hovered || forced || editing
    property bool opened: false
    property bool wide: false
    property real t: opened ? 1 : 0
    Behavior on t { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }

    function toggle() { if (opened || forced) { forced = false; editing = false; closeT.restart(); } else { forced = true; openNow(); } }
    function openNow() { dwell.stop(); closeT.stop(); shrink.stop(); wide = true; opened = true; host.fetchWeather(); }
    onWantChanged: {
        if (hov.hovered) { closeT.stop(); if (!opened) dwell.restart(); }
        else { dwell.stop(); if (opened && !forced) closeT.restart(); }
    }
    Timer { id: dwell; interval: 150; onTriggered: if (hov.hovered) deck.openNow() }
    Timer { id: closeT; interval: 300; onTriggered: if (!deck.want) { deck.forced = false; deck.opened = false; shrink.restart(); } }
    Timer { id: shrink; interval: Glyph.t + 40; onTriggered: if (!deck.opened) deck.wide = false }

    readonly property int ph: 232
    readonly property int pw: row.width + 52
    width: wide ? Math.max(pw, 360) : 360
    height: wide ? ph + 52 + 14 : 6

    Item {
        anchors.fill: parent
        HoverHandler { id: hov }

        Row {
            visible: !deck.wide
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
            spacing: 6
            Repeater { model: 5; Rectangle { width: 4; height: 4; radius: 2; color: Glyph.mute; opacity: 0.7 } }
        }

        Rectangle {
            id: panel
            visible: deck.wide
            anchors.horizontalCenter: parent.horizontalCenter
            y: (1 - deck.t) * (height + 14) + 0
            width: deck.pw
            height: deck.ph + 52
            opacity: deck.t
            radius: 40
            color: Glyph.s1
            border { width: 1; color: Glyph.s2 }

            Loader {
                active: deck.wide
                x: 26; y: 26
                sourceComponent: Row {
                    spacing: 16
                    Repeater {
                        model: ["clock", "weather", "perf", "media"]
                        Row {
                            id: cell
                            required property string modelData
                            required property int index
                            spacing: 16
                            Image {
                                visible: cell.index > 0
                                width: 4; height: deck.ph
                                fillMode: Image.TileVertically
                                source: "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="4" height="10"><circle cx="2" cy="5" r="1.5" fill="#' + Glyph.hex(Glyph.s3) + '"/></svg>')
                            }
                            Loader { sourceComponent: ({ clock: clockC, weather: weatherC, perf: perfC, media: mediaC })[cell.modelData] }
                        }
                    }
                }
            }
        }
    }

    QtObject { id: row; readonly property real width: 216 + 188 + 300 + 260 + 3 * 36 }

    // R
    property date now: new Date()
    Timer { running: deck.wide; interval: 5000; repeat: true; triggeredOnStart: true; onTriggered: deck.now = new Date() }
    function week(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    function hm(d) { return d ? Qt.formatTime(d, "hh:mm") : "--:--"; }
    readonly property var en: Qt.locale("en_US")

    component Seg: Row {
        property int n: 24
        property real f: 0
        spacing: 3
        Repeater {
            model: parent.n
            Rectangle {
                required property int index
                width: (parent.width - (parent.n - 1) * 3) / parent.n; height: parent.height; radius: height / 2
                color: index < Math.round(parent.n * Math.max(0, Math.min(1, parent.f))) ? Glyph.fg : Glyph.s3
            }
        }
    }
    component Gauge: Item {
        property real f: 0
        property string label: ""
        width: 88; height: 112
        Ring { width: 88; height: 88; n: 32; dot: 5; f: parent.f }
        Num { anchors.centerIn: parent; anchors.verticalCenterOffset: 0; text: Math.round(parent.f * 100); px: 30 }
        Lb { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: parent.label; px: 10 }
    }

    Component {
        id: clockC
        Column {
            width: 216
            Lb { text: deck.en.dayName(deck.now.getDay()) }
            Num { topPadding: lead + 10; text: Qt.formatTime(deck.now, "hh:mm"); px: 70 }
            Lb { topPadding: 12; text: deck.en.toString(deck.now, "d MMMM") + " · week " + deck.week(deck.now) }
            Item { width: 1; height: 24 }
            Seg { width: parent.width; height: 6; f: deck.host.wx.ok ? (deck.now - deck.host.wx.rise) / (deck.host.wx.set - deck.host.wx.rise) : 0 }
            Item {
                width: parent.width; height: 28
                Lb { y: 12; text: "↑ " + deck.hm(deck.host.wx.rise); px: 11 }
                Lb { y: 12; anchors.right: parent.right; text: "↓ " + deck.hm(deck.host.wx.set); px: 11 }
            }
        }
    }

    Component {
        id: weatherC
        Item {
            id: wc
            width: 188
            height: deck.ph

            // C
            Column {
                visible: !deck.editing
                width: parent.width
                Item {
                    width: parent.width; height: 20
                    Lb { width: parent.width - 26; elide: Text.ElideRight; text: deck.host.wx.ok ? deck.host.wxName(deck.host.wx.code) + (deck.host.wx.place ? " · " + deck.host.wx.place : "") : "no sky" }
                    Item {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: 22; height: 22
                        Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: "configure-symbolic"; isMask: true; color: gear.containsMouse ? Glyph.fg : Glyph.grey }
                        MouseArea { id: gear; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: deck.editing = true }
                    }
                }
                Item { width: 1; height: 10 }
                Row {
                    spacing: 10
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 48; height: 48
                        source: deck.host.wxIcon(deck.host.wx.code ?? 3, deck.host.wx.day)
                        isMask: true; color: Glyph.fg
                        layer.enabled: true
                        layer.effect: Dm { step: 3 }
                    }
                    Num { anchors.verticalCenter: parent.verticalCenter; text: deck.host.wx.ok ? Math.round(deck.host.wx.temp) + "°" : "--"; px: 50 }
                }
                Lb { topPadding: 8; visible: deck.host.wx.ok; text: "feels " + Math.round(deck.host.wx.feels) + "° · " + Math.round(deck.host.wx.wind) + " m/s"; px: 11 }
                Item { width: 1; height: 18 }
                Row {
                    spacing: 8
                    Repeater {
                        model: deck.host.wx.days
                        Column {
                            required property var modelData
                            required property int index
                            width: 41; spacing: 4
                            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: deck.en.dayName((deck.now.getDay() + index + 1) % 7, Locale.ShortFormat); px: 10 }
                            Kirigami.Icon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 24; height: 24
                                source: deck.host.wxIcon(modelData.code, true)
                                isMask: true; color: Glyph.fg
                                layer.enabled: true
                                layer.effect: Dm { step: 2 }
                            }
                            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.max) + "°"; px: 11; color: Glyph.fg }
                            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.min) + "°"; px: 11 }
                        }
                    }
                }
            }

            // E
            Column {
                id: ed
                visible: deck.editing
                width: parent.width
                spacing: 10
                property var results: []
                property string note: ""
                function search() {
                    const q = box.text.trim();
                    if (q.length < 2) { results = []; note = ""; return; }
                    note = "searching…";
                    const x = new XMLHttpRequest();
                    x.onreadystatechange = function () {
                        if (x.readyState !== 4) return;
                        if (x.status !== 200) { ed.note = "no connection"; return; }
                        try {
                            const j = JSON.parse(x.responseText);
                            ed.results = (j.results || []).map(r => ({ name: r.name, sub: [r.admin1, r.country].filter(v => !!v).join(", "), lat: r.latitude, lon: r.longitude }));
                            ed.note = ed.results.length ? "" : "nothing found";
                        } catch (e) { ed.note = "no connection"; }
                    };
                    x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=4&language=en&format=json&name=" + encodeURIComponent(q));
                    x.send();
                }
                onVisibleChanged: if (visible) { box.text = ""; results = []; note = ""; box.forceActiveFocus(); }

                Item {
                    width: parent.width; height: 20
                    Lb { text: "location" }
                    Item {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: 22; height: 22
                        Lb { anchors.centerIn: parent; text: "✕"; color: cl.containsMouse ? Glyph.fg : Glyph.grey }
                        MouseArea { id: cl; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: deck.editing = false }
                    }
                }
                Rectangle {
                    width: parent.width; height: 40; radius: 20
                    color: Glyph.s2
                    TextInput {
                        id: box
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 16 }
                        color: Glyph.fg; selectionColor: Glyph.fg; selectedTextColor: Glyph.ink
                        font { family: Glyph.ui; pixelSize: 15 }
                        cursorDelegate: Rectangle { width: 2; color: Glyph.red }
                        clip: true
                        onTextChanged: find.restart()
                        onAccepted: { find.stop(); ed.search(); }
                        Keys.onEscapePressed: deck.editing = false
                        Text { visible: !box.text; text: "city, e.g. Villahermosa"; color: Glyph.grey; font: box.font }
                    }
                    Timer { id: find; interval: 550; onTriggered: ed.search() }
                }
                Lb { visible: ed.note !== ""; text: ed.note; px: 11 }
                Repeater {
                    model: ed.results
                    Rectangle {
                        required property var modelData
                        width: ed.width; height: 38; radius: 19
                        color: rm.containsMouse ? Glyph.s3 : Glyph.s2
                        Column {
                            anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 12 }
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.name; color: Glyph.fg; renderType: Text.NativeRendering; font { family: Glyph.ui; pixelSize: 13 } }
                            Lb { width: parent.width; elide: Text.ElideRight; text: modelData.sub; px: 9 }
                        }
                        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { deck.host.setLocation(modelData.lat, modelData.lon, modelData.name); deck.editing = false; } }
                    }
                }
                Rectangle {
                    visible: deck.host.loc.manual
                    width: parent.width; height: 36; radius: 18
                    color: au.containsMouse ? Glyph.s3 : "transparent"
                    border { width: 1; color: Glyph.s3 }
                    Lb { anchors.centerIn: parent; text: "detect automatically"; color: Glyph.fg }
                    MouseArea { id: au; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { deck.host.autoLocation(); deck.editing = false; } }
                }
            }
        }
    }

    // R
    Component {
        id: perfC
        Column {
            id: perf
            width: 300
            property var net: []
            SysStats { id: st }
            Timer {
                running: deck.wide; interval: 2000; repeat: true
                onTriggered: perf.net = perf.net.concat([[st.rx, st.tx]]).slice(-20)
            }
            Row {
                spacing: 18
                Gauge { f: st.cpu; label: "cpu · " + Math.round(st.temp) + "°" }
                Gauge { f: st.mem; label: "mem · " + st.memG.toFixed(1) + "g" }
                Gauge { f: st.gpu; label: "gpu · " + Math.round(st.gpuTemp) + "°" }
            }
            Item { width: 1; height: 14 }
            Row {
                spacing: 8
                Repeater {
                    model: [0, 1]
                    Item {
                        id: nc
                        required property int modelData
                        width: 146; height: 66
                        readonly property real peak: { let m = 1048576; perf.net.forEach(p => { m = Math.max(m, p[nc.modelData]); }); return m; }
                        Row {
                            spacing: 2
                            Repeater {
                                model: 20
                                Column {
                                    id: col
                                    required property int index
                                    readonly property real v: { const p = perf.net[perf.net.length - 20 + index]; return p ? p[nc.modelData] / nc.peak : 0; }
                                    spacing: 2
                                    Repeater {
                                        model: 5
                                        Rectangle {
                                            required property int index
                                            width: 5; height: 5; radius: 2.5
                                            color: (4 - index) < Math.round(col.v * 5) ? Glyph.fg : Glyph.s3
                                        }
                                    }
                                }
                            }
                        }
                        Lb { anchors { left: parent.left; bottom: parent.bottom } px: 10
                             text: (nc.modelData === 0 ? "↓ " : "↑ ") + ((nc.modelData === 0 ? st.rx : st.tx) / 1048576).toFixed(1) + " MB/s" }
                    }
                }
            }
        }
    }

    // R
    Component {
        id: mediaC
        Column {
            id: mc
            width: 260
            PlayerNative { id: pl }
            readonly property var i: pl.info
            Lb { text: i.ok ? i.id : "no player"; width: parent.width; elide: Text.ElideRight }
            Item { width: 1; height: 10 }
            Row {
                spacing: 14
                Item {
                    width: 96; height: 96
                    Rectangle { anchors.fill: parent; radius: 18; color: Glyph.s2 }
                    Image {
                        id: art
                        anchors.fill: parent
                        visible: source != "" && status === Image.Ready
                        source: mc.i.ok ? mc.i.art : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(96, 96)
                        layer.enabled: true
                        layer.effect: Dm { step: 3 }
                    }
                }
                Column {
                    width: 150; spacing: 4
                    Text { width: parent.width; elide: Text.ElideRight; text: mc.i.ok ? mc.i.title : "—"; color: Glyph.fg; renderType: Text.NativeRendering; font { family: Glyph.ui; pixelSize: 16; weight: Font.Medium } }
                    Text { width: parent.width; elide: Text.ElideRight; text: mc.i.ok ? mc.i.artist : ""; color: Glyph.grey; renderType: Text.NativeRendering; font { family: Glyph.ui; pixelSize: 13 } }
                }
            }
            Item { width: 1; height: 16 }
            Seg { width: parent.width; height: 6; n: 28; f: mc.i.ok && mc.i.len > 0 ? mc.i.pos / mc.i.len : 0 }
            Item { width: 1; height: 18 }
            Row {
                spacing: 12
                anchors.horizontalCenter: parent.horizontalCenter
                Repeater {
                    model: [["media-skip-backward-symbolic", "Previous"], ["media-playback-start-symbolic", "PlayPause"], ["media-skip-forward-symbolic", "Next"]]
                    Rectangle {
                        required property var modelData
                        width: 44; height: 44; radius: 22
                        color: b.containsMouse ? Glyph.s3 : Glyph.s2
                        Kirigami.Icon {
                            anchors.centerIn: parent; width: 22; height: 22; isMask: true; color: Glyph.fg
                            source: modelData[1] === "PlayPause" && mc.i.ok && mc.i.status === "Playing" ? "media-playback-pause-symbolic" : modelData[0]
                        }
                        MouseArea { id: b; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pl.ctl(modelData[1]) }
                    }
                }
            }
        }
    }
}
