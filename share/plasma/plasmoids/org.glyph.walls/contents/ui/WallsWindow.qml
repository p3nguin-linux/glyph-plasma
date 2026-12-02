import QtQuick
import QtQuick.Window
import QtQuick.Shapes

// P
Window {
    id: win

    property var host
    title: "Glyph Walls"
    visible: false
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: Glyph.bg

    readonly property var looks: ["dots", "vivid", "mono", "color"]
    readonly property var order: [0, 3, 1, 2]
    readonly property var list: [""].concat(host ? host.files : [])
    property string pick: ""
    readonly property int sel: Math.max(0, list.indexOf(pick))
    property int look: 0
    property int pitch: 10
    property int bright: 85
    function name(p) { return p ? p.slice(p.lastIndexOf("/") + 1).replace(/\.[^.]+$/, "") : "nothing"; }
    function go(d) { pick = list[Math.max(0, Math.min(list.length - 1, sel + d))]; }

    property string view: ""
    onPickChanged: settle.restart()
    Timer { id: settle; interval: 160; onTriggered: win.view = win.pick }

    property real pos: sel
    Behavior on pos { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
    function size(d) { d = Math.abs(d); return d < 1 ? 190 - 62 * d : Math.max(64, 128 - (d - 1) * 12); }
    readonly property var at: {
        const a = [0];
        for (let k = 1; k <= 10; k++) a.push(a[k - 1] + (size(k - 1) + size(k)) / 2 + (k === 1 ? 44 : 22));
        return a;
    }
    function off(d) {
        const a = Math.min(Math.abs(d), 9), k = Math.floor(a), x = at[k] + (at[k + 1] - at[k]) * (a - k);
        return d < 0 ? -x : x;
    }

    property real t: 0
    Behavior on t { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
    Timer { id: hideT; interval: Glyph.t + 40; onTriggered: if (win.t === 0) win.visible = false }
    function present() {
        const s = host.state;
        pick = s.path; view = s.path; look = s.look; pitch = s.pitch; bright = s.bright;
        visible = true; showFullScreen(); raise(); requestActivate();
        t = 1; stage.forceActiveFocus();
    }
    function dismiss() { t = 0; hideT.restart(); }
    function apply() { host.apply(pick, look, pitch, bright); }

    Rectangle { anchors.fill: parent; color: Glyph.bg }
    Item {
        id: base
        readonly property real s: Math.max(0.1, Math.min(parent.width / 1920, parent.height / 1080))
        width: parent.width / s; height: parent.height / s; scale: s; transformOrigin: Item.TopLeft
        opacity: win.t
        Image {
            visible: !prev.item || !prev.item.opaque
            anchors.fill: parent; fillMode: Image.Tile
            source: "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><circle cx="16" cy="16" r="1.5" fill="#' + Glyph.hex(Glyph.s2) + '"/></svg>')
        }
        Shape {
            visible: !prev.item || !prev.item.opaque
            x: base.width - 720; y: base.height - 580; width: 1100; height: 1100; opacity: 0.2
            layer.enabled: true; layer.textureSize: Qt.size(320, 320); layer.effect: Dm { step: 14 }
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: 352; centerY: 330; centerRadius: 730; focalX: 352; focalY: 330
                    GradientStop { position: 0; color: Glyph.fg }
                    GradientStop { position: 1; color: Glyph.fade(Glyph.fg, 0) }
                }
                PathAngleArc { centerX: 550; centerY: 550; radiusX: 550; radiusY: 550; startAngle: 0; sweepAngle: 360 }
            }
        }
    }
    Loader {
        id: prev
        anchors.fill: parent
        active: win.visible
        opacity: win.t
        sourceComponent: Wall {
            path: win.view
            look: win.look; pitch: win.pitch; bright: win.bright / 100
            origin: Qt.point(width / 2, height * 0.79)
        }
    }

    Item {
        id: stage
        readonly property real s: Math.max(base.s, Math.min(1, base.s * 1.25))
        readonly property real ry: height * 0.787
        width: parent.width / s; height: parent.height / s; scale: s; transformOrigin: Item.TopLeft
        opacity: win.t
        focus: true
        Keys.onPressed: e => {
            const up = e.key === Qt.Key_Up, down = e.key === Qt.Key_Down;
            if (e.key === Qt.Key_Left || e.key === Qt.Key_H) win.go(-1);
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) win.go(1);
            else if (e.key === Qt.Key_Home) win.pick = "";
            else if (e.key === Qt.Key_Tab) win.look = win.order[(win.order.indexOf(win.look) + 1) % 4];
            else if (e.key === Qt.Key_Backtab) win.look = win.order[(win.order.indexOf(win.look) + 3) % 4];
            else if ((up || down) && (e.modifiers & Qt.ShiftModifier)) win.bright = Math.max(10, Math.min(100, win.bright + (up ? 5 : -5)));
            else if (up || down) win.pitch = Math.max(4, Math.min(32, win.pitch + (up ? 1 : -1)));
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.apply();
            else if (e.key === Qt.Key_Escape) win.host.close();
            else return;
            e.accepted = true;
        }
        MouseArea {
            anchors.fill: parent
            property real acc: 0
            onWheel: w => {
                acc += w.angleDelta.y || w.angleDelta.x;
                while (Math.abs(acc) >= 120) { win.go(acc > 0 ? -1 : 1); acc -= Math.sign(acc) * 120; }
            }
        }
        Rectangle { width: parent.width; height: 380; gradient: Gradient { GradientStop { position: 0; color: Glyph.fade(Glyph.bg, 0.85) } GradientStop { position: 1; color: Glyph.fade(Glyph.bg, 0) } } }
        Rectangle { y: parent.height - height; width: parent.width; height: 460; gradient: Gradient { GradientStop { position: 0; color: Glyph.fade(Glyph.bg, 0) } GradientStop { position: 1; color: Glyph.fade(Glyph.bg, 0.9) } } }

        Column {
            x: 150 - 30 * (1 - win.t); y: 110
            Lb { text: "wallpaper · " + (win.list.length - 1) + " in ~/Wallpapers" }
            Row {
                topPadding: 18; spacing: 10
                Num { id: idx; text: String(win.sel).padStart(2, "0"); px: 150; snap: false }
                Num { anchors.baseline: idx.baseline; text: "/" + String(win.list.length - 1).padStart(2, "0"); px: 54; color: Glyph.mute }
            }
            Lb { topPadding: 22; width: 700; elide: Text.ElideRight; text: win.name(win.pick); px: 14; color: Glyph.fg }
            Lb { visible: win.list.length <= 1; topPadding: 14; text: "put images in ~/Wallpapers"; color: Glyph.grey }
        }

        Column {
            anchors { right: parent.right; rightMargin: 150 - 30 * (1 - win.t) }
            y: 110; spacing: 30
            Row {
                anchors.right: parent.right
                spacing: 6
                Lb { anchors.verticalCenter: parent.verticalCenter; rightPadding: 14; text: "look" }
                Repeater {
                    model: win.looks
                    Rectangle {
                        required property string modelData
                        required property int index
                        width: pl.implicitWidth + 40; height: 46; radius: 23
                        color: win.order.indexOf(win.look) === index ? Glyph.fg : Glyph.s2
                        Lb { id: pl; anchors.centerIn: parent; text: parent.modelData; color: win.order.indexOf(win.look) === index ? Glyph.ink : Glyph.grey }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.look = win.order[index] }
                    }
                }
            }
            Repeater {
                model: [{ k: "pitch", label: "dot · px", from: 4, to: 32 }, { k: "bright", label: "light · %", from: 10, to: 100 }]
                Item {
                    required property var modelData
                    anchors.right: parent.right
                    width: 420; height: 56
                    readonly property real v: modelData.k === "pitch" ? win.pitch : win.bright
                    Lb { text: modelData.label + " · " + Math.round(v) }
                    Row {
                        y: 28; spacing: 6
                        Repeater {
                            model: 28
                            Rectangle {
                                required property int index
                                width: 8; height: 8; radius: 4
                                color: index < Math.round((v - modelData.from) / (modelData.to - modelData.from) * 27) + 1 ? Glyph.fg : Glyph.s3
                            }
                        }
                    }
                    MouseArea {
                        x: 0; y: 20; width: 28 * 14; height: 28
                        cursorShape: Qt.PointingHandCursor
                        function set(mx) {
                            const f = Math.max(0, Math.min(1, mx / width)), val = Math.round(modelData.from + f * (modelData.to - modelData.from));
                            if (modelData.k === "pitch") win.pitch = val; else win.bright = Math.round(val / 5) * 5;
                        }
                        onPressed: m => set(m.x)
                        onPositionChanged: m => { if (pressed) set(m.x); }
                    }
                }
            }
        }

        Ring {
            x: stage.width / 2 - width / 2; y: stage.ry - height / 2
            width: win.size(0) + 36; height: width
            n: 60; dot: 4
            f: win.list.length > 1 ? win.sel / (win.list.length - 1) : 0
        }
        Repeater {
            model: win.list
            Item {
                id: th
                required property string modelData
                required property int index
                readonly property real d: index - win.pos
                visible: Math.abs(d) < 7.5
                x: stage.width / 2 + win.off(d) - 95; y: stage.ry - 95
                width: 190; height: 190
                scale: win.size(d) / 190
                opacity: 1 - Math.abs(d) * 0.12

                Loader {
                    anchors.fill: parent
                    active: th.visible && !!th.modelData
                    sourceComponent: Item {
                        layer.enabled: true
                        layer.effect: Dm { step: 6; circle: true }
                        Shape {
                            anchors.fill: parent
                            visible: img.status !== Image.Ready
                            ShapePath {
                                strokeWidth: -1
                                fillGradient: ConicalGradient {
                                    centerX: 95; centerY: 95; angle: 50
                                    GradientStop { position: 0; color: "#FFFFFF" }
                                    GradientStop { position: 0.2; color: "#444444" }
                                    GradientStop { position: 0.4; color: "#DDDDDD" }
                                    GradientStop { position: 0.6; color: "#111111" }
                                    GradientStop { position: 0.8; color: "#BBBBBB" }
                                    GradientStop { position: 1; color: "#FFFFFF" }
                                }
                                PathRectangle { width: 190; height: 190 }
                            }
                        }
                        Image {
                            id: img
                            anchors.fill: parent
                            source: "file://" + th.modelData.split("/").map(encodeURIComponent).join("/")
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(256, 256)
                            asynchronous: true
                        }
                    }
                }
                Rectangle {
                    visible: !th.modelData
                    anchors.fill: parent; radius: width / 2
                    color: Glyph.bg
                    border { width: 1; color: Glyph.s3 }
                    Lb { anchors.centerIn: parent; text: "nothing" }
                }
                Rectangle {
                    visible: th.modelData === win.host.state.path
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: th.index === win.sel ? 36 : 22 }
                    width: 10; height: 10; radius: 5
                    color: Glyph.red
                }
                TapHandler { onTapped: { if (th.index === win.sel) win.apply(); else win.pick = th.modelData; } }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }

        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 56 }
            spacing: 34
            Lb { text: "←→ browse" }
            Lb { text: "tab look" }
            Lb { text: "↑↓ dot size" }
            Lb { text: "⇧↑↓ light" }
            Lb { text: "↵ set" }
            Lb { text: "esc back"; TapHandler { onTapped: win.host.close() } }
        }
    }
}
