import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import QtQuick.Effects
import org.kde.taskmanager as TaskManager

// H
PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.tr("Edit Glyph Home (move / scale)", "Editar Glyph Home (mover / escalar)")
            icon.name: "configure"
            onTriggered: root.editing = !root.editing
        }
    ]

    readonly property var cfg: Plasmoid.configuration
    readonly property bool es: cfg.spanish
    function tr(en, esp) { return es ? esp : en; }
    readonly property string codeDir: decodeURIComponent(Qt.resolvedUrl("../code/").toString().replace("file://", ""))

    // E
    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.ActivityInfo { id: act }
    TaskManager.TasksModel {
        id: tasks
        virtualDesktop: vdi.currentDesktop
        activity: act.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
        filterMinimized: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    property bool covered: false
    function checkCovered() {
        let c = false;
        for (let i = 0; i < tasks.count; ++i) {
            const ix = tasks.index(i, 0);
            if (String(tasks.data(ix, Qt.DisplayRole) || "").indexOf("Glyph ") === 0) continue;
            if (tasks.data(ix, TaskManager.AbstractTasksModel.IsFullScreen) === true
                || tasks.data(ix, TaskManager.AbstractTasksModel.IsMaximized) === true) { c = true; break; }
        }
        if (covered !== c) covered = c;
    }
    function relevant(ix, roles) {
        if (!roles || roles.length === 0) return true;
        for (let i = 0; i < roles.length; ++i) if (roles[i] !== Qt.DisplayRole && roles[i] !== Qt.DecorationRole) return true;
        return String(tasks.data(ix, Qt.DisplayRole) || "").indexOf("Glyph ") === 0;
    }
    Connections {
        target: tasks
        function onCountChanged() { root.checkCovered(); }
        function onDataChanged(topLeft, bottomRight, roles) { if (root.relevant(topLeft, roles)) root.checkCovered(); }
    }
    Timer { running: true; interval: 400; onTriggered: root.checkCovered() }
    readonly property bool home: !covered

    // R
    property date now: new Date()
    property bool dim: false
    onHomeChanged: if (home) now = new Date()
    Timer { running: root.home; interval: 5000; repeat: true; onTriggered: root.now = new Date() }
    Timer { running: root.home && root.cfg.blink; interval: 500; repeat: true; onTriggered: root.dim = !root.dim }

    readonly property var loc: Qt.locale(es ? "es_ES" : "en_US")
    function hh(d) { const h = d.getHours(); return cfg.clock24 ? String(h).padStart(2, "0") : String(h % 12 || 12); }
    function week(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    readonly property string hello: {
        const h = now.getHours();
        return h < 5 ? tr("Good night", "Buenas noches") : h < 12 ? tr("Good morning", "Buenos días")
             : h < 18 ? tr("Good afternoon", "Buenas tardes") : tr("Good evening", "Buenas noches");
    }

    property string user: ""
    Exec { id: whoami; onResult: (cmd, out) => root.user = out }
    Component.onCompleted: whoami.run("id -un")

    // S
    Loader { id: statsL; active: root.home; sourceComponent: SysStats {} }
    readonly property real cpu: statsL.item ? statsL.item.cpu : 0
    readonly property real mem: statsL.item ? statsL.item.mem : 0
    readonly property real memG: statsL.item ? statsL.item.memG : 0
    readonly property real disk: statsL.item ? statsL.item.disk : 0
    readonly property real temp: statsL.item ? statsL.item.temp : 0
    readonly property real gpu: statsL.item ? statsL.item.gpu : 0
    readonly property real gpuTemp: statsL.item ? statsL.item.gpuTemp : 0
    property var hist: []
    Timer {
        running: root.home; interval: 1765; repeat: true
        onTriggered: root.hist = root.hist.concat([root.cpu]).slice(-34)
    }

    // P
    function isOn(id) { return lget(id).on; }

    property var wx: ({ ok: false })
    function wxIcon(code, day) {
        const n = day === 0;
        if (code === 0) return n ? "weather-clear-night-symbolic" : "weather-clear-symbolic";
        if (code <= 2) return n ? "weather-few-clouds-night-symbolic" : "weather-few-clouds-symbolic";
        if (code === 3) return "weather-overcast-symbolic";
        if (code <= 48) return "weather-fog-symbolic";
        if (code <= 57) return "weather-showers-scattered-symbolic";
        if (code <= 67) return "weather-showers-symbolic";
        if (code <= 77) return "weather-snow-symbolic";
        if (code <= 82) return "weather-showers-symbolic";
        if (code <= 86) return "weather-snow-scattered-symbolic";
        return "weather-storm-symbolic";
    }
    function wxName(code) {
        const en = code === 0 ? "clear" : code <= 2 ? "partly cloudy" : code === 3 ? "overcast" : code <= 48 ? "fog" : code <= 57 ? "drizzle"
                 : code <= 67 ? "rain" : code <= 77 ? "snow" : code <= 82 ? "showers" : code <= 86 ? "snow showers" : "storm";
        const esp = code === 0 ? "despejado" : code <= 2 ? "parcial" : code === 3 ? "nublado" : code <= 48 ? "niebla" : code <= 57 ? "llovizna"
                  : code <= 67 ? "lluvia" : code <= 77 ? "nieve" : code <= 82 ? "chubascos" : code <= 86 ? "nevada" : "tormenta";
        return tr(en, esp);
    }
    function fetchWeather() {
        function go(lat, lon) {
            const x = new XMLHttpRequest();
            x.onreadystatechange = function () {
                if (x.readyState !== 4 || x.status !== 200) return;
                try {
                    const j = JSON.parse(x.responseText);
                    root.wx = { ok: true, temp: j.current.temperature_2m, code: j.current.weather_code, day: j.current.is_day,
                                min: j.daily.temperature_2m_min[0], max: j.daily.temperature_2m_max[0] };
                } catch (e) { }
            };
            x.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
                + "&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=1");
            x.send();
        }
        if (cfg.lat && cfg.lon) { go(cfg.lat, cfg.lon); return; }
        const y = new XMLHttpRequest();
        y.onreadystatechange = function () {
            if (y.readyState !== 4 || y.status !== 200) return;
            const p = y.responseText.trim().split(",");
            if (p.length === 2) go(p[0], p[1]);
        };
        y.open("GET", "https://ipinfo.io/loc");
        y.send();
    }
    Timer { running: root.home && root.isOn("weather"); interval: 1800000; repeat: true; triggeredOnStart: true; onTriggered: root.fetchWeather() }

    property var bat: ({ ok: false, pct: 0, charging: false })
    Exec {
        id: batExec
        onResult: (cmd, out) => {
            const l = out.split("\n");
            const pct = parseInt(l[0]);
            root.bat = isNaN(pct) ? { ok: false, pct: 0, charging: false } : { ok: true, pct: pct, charging: (l[1] || "") === "Charging" };
        }
    }
    Timer {
        running: root.home && root.isOn("battery"); interval: 30000; repeat: true; triggeredOnStart: true
        onTriggered: batExec.run("cat /sys/class/power_supply/BAT*/capacity /sys/class/power_supply/BAT*/status 2>/dev/null | head -n 2")
    }

    property var buds: ({ kind: "vol", name: "", pct: 0 })
    Exec {
        id: budsExec
        onResult: (cmd, out) => {
            const f = out.split("|");
            if (f.length >= 3) root.buds = { kind: f[0], name: f[1], pct: Math.max(0, Math.min(100, parseInt(f[2]) || 0)) };
        }
    }
    Timer { running: root.home && root.isOn("buds"); interval: 10000; repeat: true; triggeredOnStart: true; onTriggered: budsExec.run("sh '" + root.codeDir + "buds.sh'") }

    Loader { id: mprisL; active: root.home && root.isOn("player"); source: Qt.resolvedUrl("PlayerNative.qml") }
    readonly property bool nativePlayer: mprisL.status === Loader.Ready && mprisL.item !== null && mprisL.item.info !== undefined
    property var plScript: ({ ok: false })
    readonly property var pl: nativePlayer ? mprisL.item.info : plScript
    Exec {
        id: plExec
        onResult: (cmd, out) => {
            const f = out.split("|");
            root.plScript = f.length >= 7 && f[0] ? { ok: true, svc: f[0], status: f[1], id: f[2], title: f[3], artist: f[4], pos: Number(f[5]) || 0, len: Number(f[6]) || 0, art: f[7] || "" } : { ok: false };
        }
    }
    Exec { id: ctlExec }
    Timer {
        running: root.home && root.isOn("player") && !root.nativePlayer && mprisL.status !== Loader.Loading
        interval: 2000; repeat: true; triggeredOnStart: true
        onTriggered: plExec.run("sh '" + root.codeDir + "player.sh'")
    }
    function ctl(what) {
        if (nativePlayer) { mprisL.item.ctl(what); return; }
        if (!plScript.ok) return;
        ctlExec.run("sh '" + codeDir + "player-ctl.sh' '" + plScript.svc + "' " + what);
        plRefresh.restart();
    }
    Timer { id: plRefresh; interval: 400; onTriggered: plExec.run("sh '" + root.codeDir + "player.sh'") }

    // D
    property bool editing: false
    property Item vw: null
    readonly property real vwW: vw ? vw.width : 1920
    readonly property real vwH: vw ? vw.height : 1080
    readonly property real ss: Math.max(0.1, Math.min(vwW / 1920, vwH / 1080))
    readonly property real zoom: Math.max(0.5, Math.min(2.5, cfg.zoom))

    readonly property var ids: ["clock", "greeting", "calendar", "cat", "cpu", "ram", "graph", "system", "weather", "battery", "disk", "gpu", "buds", "player"]
    readonly property var names: ({
        clock: tr("clock", "reloj"), greeting: tr("greeting", "saludo"), calendar: tr("calendar", "calendario"), cat: tr("cat", "gatito"),
        cpu: "cpu", ram: "ram", graph: tr("cpu graph", "gráfica cpu"), system: tr("system", "sistema"),
        weather: tr("weather", "clima"), battery: tr("battery", "batería"), disk: tr("disk", "disco"), gpu: "gpu",
        buds: tr("buds / volume", "audífonos / volumen"), player: tr("player", "reproductor")
    })
    function d(x, y, on) { return { fx: x / 1920, fy: y / 1080, s: 1, on: on }; }
    readonly property var defaults: ({
        clock: d(182, 150, true), greeting: d(188, 560, true),
        calendar: d(1140, 150, true), cat: d(1380, 150, true), cpu: d(1620, 150, true),
        ram: d(1140, 390, true), graph: d(1380, 390, true), system: d(1140, 630, true),
        player: d(182, 730, true), battery: d(682, 730, false), disk: d(912, 730, false),
        weather: d(650, 450, false), gpu: d(890, 450, false), buds: d(1140, 870, false)
    })
    function parseLayout(s) { try { return JSON.parse(s || "{}"); } catch (e) { return {}; } }
    readonly property var lay: parseLayout(cfg.layout)
    function lget(id) { const u = lay[id]; return u ? Object.assign({}, defaults[id], u) : defaults[id]; }
    function put(id, patch) {
        const n = Object.assign({}, lay);
        n[id] = Object.assign({}, lget(id), patch);
        cfg.layout = JSON.stringify(n);
    }
    function resetAll() { cfg.layout = "{}"; cfg.zoom = 1.0; }
    function setZoom(z) { cfg.zoom = Math.round(Math.max(0.5, Math.min(2.5, z)) * 100) / 100; }
    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

    fullRepresentation: Item {
        id: view

        implicitWidth: Screen.width
        implicitHeight: Screen.height
        Layout.minimumWidth: Screen.width
        Layout.minimumHeight: Screen.height
        Layout.preferredWidth: Screen.width
        Layout.preferredHeight: Screen.height
        Component.onCompleted: root.vw = view

        // R
        Elem {
            id: eClock
            eid: "clock"
            Column {
                spacing: Math.round(43 * eClock.u)
                Row {
                    Num { text: root.hh(root.now); px: Math.round(300 * eClock.u) }
                    Num { text: ":"; px: Math.round(300 * eClock.u); opacity: root.cfg.blink && root.dim ? 0.2 : 1 }
                    Num { text: Qt.formatTime(root.now, "mm"); px: Math.round(300 * eClock.u) }
                }
                Lb {
                    u: eClock.u
                    px: 14
                    x: Math.round(8 * eClock.u)
                    text: root.loc.toString(root.now, "dddd · d MMMM") + " · " + root.tr("week", "semana") + " " + root.week(root.now)
                }
            }
        }
        Elem {
            id: eGreet
            eid: "greeting"
            Text {
                textFormat: Text.StyledText
                renderType: Text.NativeRendering
                font.hintingPreference: Font.PreferFullHinting
                text: root.hello + ",<br><font color=\"" + Glyph.grey + "\">" + (root.cfg.name || root.user) + ".</font>"
                font { family: Glyph.ui; pixelSize: Math.max(18, Math.round(54 * eGreet.u)); weight: Font.Light }
                lineHeight: 1.1
                color: Glyph.fg
            }
        }

        // B
        Elem {
            id: eCal; eid: "calendar"; nw: 220; nh: 220
            W {
                id: t1
                u: eCal.u
                Column {
                    x: t1.s(24)
                    y: t1.s(24)
                    width: parent.width - t1.s(48)
                    Lb { u: eCal.u; text: root.loc.monthName(root.now.getMonth()) }
                    Num { width: parent.width; fit: true; topPadding: lead + t1.s(8); text: root.now.getDate(); px: t1.s(118) }
                    Row {
                        width: parent.width
                        topPadding: t1.s(14)
                        Repeater {
                            model: root.es ? ["L", "M", "X", "J", "V", "S", "D"] : ["M", "T", "W", "T", "F", "S", "S"]
                            Text {
                                required property string modelData
                                required property int index
                                readonly property bool today: (root.now.getDay() + 6) % 7 === index
                                width: parent.width / 7
                                horizontalAlignment: Text.AlignHCenter
                                renderType: Text.NativeRendering
                font.hintingPreference: Font.PreferFullHinting
                                text: modelData
                                font { family: Glyph.mono; pixelSize: Math.max(10, t1.s(11)) }
                                color: today ? Glyph.fg : Glyph.grey
                                Rectangle { visible: parent.today; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: t1.s(10); height: Math.max(2, t1.s(2)); color: Glyph.fg }
                            }
                        }
                    }
                }
            }
        }
        Elem {
            id: eCat; eid: "cat"; nw: 220; nh: 220
            W {
                id: cw
                u: eCat.u
                AnimatedImage { id: cat; anchors.fill: fx; opacity: 0; source: "cat.gif"; playing: root.home && eCat.visible }
                ShaderEffect {
                    id: fx
                    anchors { fill: parent; margins: cw.s(12) }
                    readonly property size size: Qt.size(width, height)
                    readonly property point origin: Qt.point(0, 0)
                    readonly property size cropA: Qt.size(1, 1)
                    readonly property size cropB: cropA
                    readonly property color lo: Glyph.light ? Glyph.fg : Glyph.bg
                    readonly property color hi: Glyph.light ? Glyph.bg : Glyph.fg
                    readonly property color bg: cw.color
                    readonly property real pitch: Math.max(3, cw.s(6))
                    readonly property real dots: 1
                    readonly property real mono: 1
                    readonly property real bright: 1
                    readonly property real wave: 0
                    readonly property real hasA: cat.status === Image.Ready ? 1 : 0
                    readonly property real hasB: 0
                    readonly property var srcA: cat
                    readonly property var srcB: cat
                    fragmentShader: Qt.resolvedUrl("shaders/wall.frag.qsb")
                }
            }
        }
        Elem { id: eCpu; eid: "cpu"; nw: 220; nh: 220; RingT { u: eCpu.u; f: root.cpu; value: String(Math.round(root.cpu * 100)); label: "cpu %" } }
        Elem { id: eRam; eid: "ram"; nw: 220; nh: 220; RingT { u: eRam.u; f: root.mem; value: String(Math.round(root.mem * 100)); label: "ram %" } }
        Elem {
            id: eGraph; eid: "graph"; nw: 480; nh: 220
            W {
                id: t2
                u: eGraph.u
                span: 2
                Column {
                    anchors { left: parent.left; right: parent.right; leftMargin: t2.s(34); rightMargin: t2.s(34); verticalCenter: parent.verticalCenter }
                    spacing: t2.s(16)
                    Lb { u: eGraph.u; text: "cpu · 60 s" }
                    Grid {
                        id: spark
                        width: parent.width
                        columns: 34
                        spacing: Math.max(2, t2.s(4))
                        readonly property real dd: (width - 33 * spacing) / 34
                        Repeater {
                            model: 34 * 8
                            Rectangle {
                                required property int index
                                readonly property int xi: index % 34
                                readonly property int up: 8 - Math.floor(index / 34)
                                readonly property int h: Math.round(1 + 6 * (root.hist[xi - 34 + root.hist.length] ?? 0))
                                width: spark.dd
                                height: spark.dd
                                radius: spark.dd / 2
                                color: up === h ? Glyph.fg : up < h ? Glyph.grey : Glyph.s2
                            }
                        }
                    }
                }
            }
        }
        Elem {
            id: eSys; eid: "system"; nw: 700; nh: 220
            W {
                id: t3
                u: eSys.u
                span: 3
                Grid {
                    x: t3.s(34)
                    anchors.verticalCenter: parent.verticalCenter
                    columns: 2
                    columnSpacing: t3.s(36)
                    rowSpacing: t3.s(20)
                    Stat { u: eSys.u; label: "cpu"; value: Math.round(root.cpu * 100) + "%" }
                    Stat { u: eSys.u; label: "mem"; value: root.memG.toFixed(1) + "G" }
                    Stat { u: eSys.u; label: root.tr("temp", "temp"); value: root.temp > 0 ? Math.round(root.temp) + "°" : "--" }
                    Stat { u: eSys.u; label: root.tr("disk", "disco"); value: Math.round(root.disk * 100) + "%" }
                }
                Column {
                    x: t3.s(400)
                    width: parent.width - t3.s(400) - t3.s(34)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: t3.s(16)
                    Lb { u: eSys.u; text: "cpu · 60 s" }
                    Grid {
                        id: spark2
                        width: parent.width
                        columns: 20
                        spacing: Math.max(2, t3.s(4))
                        readonly property real dd: (width - 19 * spacing) / 20
                        Repeater {
                            model: 20 * 8
                            Rectangle {
                                required property int index
                                readonly property int xi: index % 20
                                readonly property int up: 8 - Math.floor(index / 20)
                                readonly property int h: Math.round(1 + 6 * (root.hist[xi - 20 + root.hist.length] ?? 0))
                                width: spark2.dd
                                height: spark2.dd
                                radius: spark2.dd / 2
                                color: up === h ? Glyph.fg : up < h ? Glyph.grey : Glyph.s2
                            }
                        }
                    }
                }
            }
        }

        // P
        Elem {
            id: eWea; eid: "weather"; nw: 220; nh: 220
            W {
                id: t4
                u: eWea.u
                round: true
                Column {
                    anchors.centerIn: parent
                    Kirigami.Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: t4.s(72)
                        height: width
                        source: root.wx.ok ? root.wxIcon(root.wx.code, root.wx.day) : "weather-none-available-symbolic"
                        isMask: true
                        color: Glyph.fg
                        layer.enabled: true
                        layer.effect: Dm { step: Math.max(3, t4.s(4)) }
                    }
                    Num { width: t4.s(150); fit: true; horizontalAlignment: Text.AlignHCenter; anchors.horizontalCenter: parent.horizontalCenter; topPadding: lead + t4.s(6); text: root.wx.ok ? Math.round(root.wx.temp) + "°" : "--"; px: t4.s(62) }
                    Lb {
                        anchors.horizontalCenter: parent.horizontalCenter
                        u: eWea.u
                        topPadding: t4.s(8)
                        width: Math.min(implicitWidth, t4.s(160))
                        elide: Text.ElideRight
                        text: root.wx.ok ? root.wxName(root.wx.code) + " · " + Math.round(root.wx.min) + "°/" + Math.round(root.wx.max) + "°" : root.tr("no sky", "sin cielo")
                    }
                }
            }
        }
        Elem {
            id: eBat; eid: "battery"; nw: 220; nh: 220
            RingT {
                u: eBat.u
                f: root.bat.pct / 100
                value: root.bat.ok ? String(root.bat.pct) : "--"
                label: root.bat.charging ? root.tr("charging", "cargando") : root.tr("battery", "batería")
                on: !root.bat.charging && root.bat.ok && root.bat.pct < 15 ? Glyph.red : Glyph.fg
            }
        }
        Elem { id: eDisk; eid: "disk"; nw: 220; nh: 220; RingT { u: eDisk.u; f: root.disk; value: String(Math.round(root.disk * 100)); label: root.tr("disk %", "disco %") } }
        Elem { id: eGpu; eid: "gpu"; nw: 220; nh: 220; RingT { u: eGpu.u; f: root.gpu; value: String(Math.round(root.gpu * 100)); label: "gpu · " + Math.round(root.gpuTemp) + "°" } }
        Elem {
            id: eBuds; eid: "buds"; nw: 220; nh: 220
            RingT {
                u: eBuds.u
                f: root.buds.pct / 100
                value: String(root.buds.pct)
                label: root.buds.kind === "bud" ? (root.buds.name || "buds") : root.tr("volume", "volumen")
                icon: root.buds.kind === "bud" ? "audio-headphones-symbolic" : "audio-volume-high-symbolic"
            }
        }
        Elem {
            id: ePl; eid: "player"; nw: 480; nh: 220
            W {
                id: t5
                u: ePl.u
                span: 2
                Item {
                    id: art
                    x: t5.s(28)
                    anchors.verticalCenter: parent.verticalCenter
                    width: t5.s(150)
                    height: width
                    Image {
                        id: artImg
                        anchors.fill: parent
                        opacity: 0
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(width * 2, height * 2)
                        source: root.pl.ok && root.pl.art ? root.pl.art : ""
                    }
                    Kirigami.Icon {
                        anchors.fill: parent
                        visible: artImg.status !== Image.Ready
                        source: "multimedia-player-symbolic"
                        isMask: true
                        color: Glyph.fg
                        layer.enabled: true
                        layer.effect: Dm { step: Math.max(3, t5.s(6)) }
                    }
                    ShaderEffect {
                        id: artFx
                        anchors.fill: parent
                        visible: artImg.status === Image.Ready
                        readonly property real iar: artImg.implicitWidth / Math.max(1, artImg.implicitHeight)
                        readonly property size size: Qt.size(width, height)
                        readonly property point origin: Qt.point(0, 0)
                        readonly property size cropA: iar > 1 ? Qt.size(1 / iar, 1) : Qt.size(1, iar)
                        readonly property size cropB: cropA
                        readonly property color lo: Glyph.light ? Glyph.fg : Glyph.bg
                        readonly property color hi: Glyph.light ? Glyph.bg : Glyph.fg
                        readonly property color bg: t5.color
                        readonly property real pitch: Math.max(3, t5.s(6))
                        readonly property real dots: 1
                        readonly property real mono: 1
                        readonly property real bright: 1
                        readonly property real wave: 0
                        readonly property real hasA: artImg.status === Image.Ready ? 1 : 0
                        readonly property real hasB: 0
                        readonly property var srcA: artImg
                        readonly property var srcB: artImg
                        fragmentShader: Qt.resolvedUrl("shaders/wall.frag.qsb")
                        layer.enabled: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: artMask }
                    }
                    Item {
                        id: artMask
                        anchors.fill: parent
                        visible: false
                        layer.enabled: true
                        Rectangle { anchors.fill: parent; radius: width / 2 }
                    }
                }
                Column {
                    anchors { left: art.right; leftMargin: t5.s(24); right: parent.right; rightMargin: t5.s(28); verticalCenter: parent.verticalCenter }
                    Lb { u: ePl.u; width: parent.width; elide: Text.ElideRight; text: root.tr("now playing", "sonando") + " · " + (root.pl.ok ? root.pl.id : root.tr("silence", "silencio")) }
                    Text {
                        width: parent.width
                        topPadding: t5.s(10)
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                font.hintingPreference: Font.PreferFullHinting
                        text: root.pl.ok && root.pl.title ? root.pl.title : root.tr("Nothing on", "Nada sonando")
                        font { family: Glyph.ui; pixelSize: Math.max(14, t5.s(26)); weight: Font.DemiBold }
                        color: Glyph.fg
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering
                font.hintingPreference: Font.PreferFullHinting
                        text: root.pl.ok ? root.pl.artist : ""
                        font { family: Glyph.ui; pixelSize: Math.max(11, t5.s(15)) }
                        color: Glyph.grey
                    }
                    Item { width: 1; height: t5.s(16) }
                    Seg { width: parent.width; height: Math.max(4, t5.s(6)); f: root.pl.ok && root.pl.len > 0 ? root.pl.pos / root.pl.len : 0 }
                    Item { width: 1; height: t5.s(14) }
                    Row {
                        spacing: t5.s(14)
                        Ctl { u: ePl.u; icon: "media-skip-backward-symbolic"; size: 22; onClicked: root.ctl("Previous") }
                        Ctl { u: ePl.u; icon: root.pl.ok && root.pl.status === "Playing" ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; size: 22; play: 52; onClicked: root.ctl("PlayPause") }
                        Ctl { u: ePl.u; icon: "media-skip-forward-symbolic"; size: 22; onClicked: root.ctl("Next") }
                    }
                }
            }
        }

        // E
        Rectangle {
            visible: !root.editing
            anchors { top: parent.top; right: parent.right; topMargin: 14; rightMargin: 14 }
            width: 36
            height: 36
            radius: 18
            color: gearMa.containsMouse ? Glyph.s2 : "transparent"
            opacity: gearMa.containsMouse ? 1 : 0.35
            Kirigami.Icon { anchors.centerIn: parent; width: 18; height: 18; source: "configure-symbolic"; isMask: true; color: Glyph.fg }
            MouseArea { id: gearMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.editing = true }
        }

        // B
        Rectangle {
            visible: root.editing
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 18 }
            z: 100
            width: Math.min(view.width - 40, 900)
            height: bar.implicitHeight + 32
            radius: 24
            color: Glyph.s1
            border { width: 1; color: Glyph.s3 }

            Column {
                id: bar
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 12
                Flow {
                    width: parent.width
                    spacing: 8
                    Btn { label: root.tr("done", "hecho"); on: true; onClicked: root.editing = false }
                    Btn { label: root.tr("size −", "tamaño −"); onClicked: root.setZoom(root.cfg.zoom - 0.1) }
                    Btn { label: Math.round(root.zoom * 100) + "%" }
                    Btn { label: root.tr("size +", "tamaño +"); onClicked: root.setZoom(root.cfg.zoom + 0.1) }
                    Btn { label: "24h"; on: root.cfg.clock24; onClicked: root.cfg.clock24 = !root.cfg.clock24 }
                    Btn { label: root.tr("blink", "parpadeo"); on: root.cfg.blink; onClicked: root.cfg.blink = !root.cfg.blink }
                    Btn { label: root.tr("spanish", "español"); on: root.cfg.spanish; onClicked: root.cfg.spanish = !root.cfg.spanish }
                    Btn { label: root.tr("reset", "restaurar"); onClicked: root.resetAll() }
                }
                Lb { text: root.tr("show / hide pieces", "mostrar / ocultar piezas"); px: 11 }
                Flow {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: root.ids
                        Btn {
                            required property string modelData
                            label: root.names[modelData]
                            on: root.lget(modelData).on
                            onClicked: root.put(modelData, { on: !root.lget(modelData).on })
                        }
                    }
                }
                Lb { text: root.tr("drag to move · red dot in the corner to scale", "arrastra para mover · punto rojo de la esquina para escalar"); px: 11 }
            }
        }
    }

    // P
    component Elem: Item {
        id: el

        property string eid
        property real nw: -1
        property real nh: -1
        default property alias content: holder.data

        readonly property var st: root.lget(eid)
        property bool dragging: false
        property real tx: 0
        property real ty: 0
        property bool sizing: false
        property real ts: 1
        readonly property real es: sizing ? ts : st.s
        readonly property real u: root.ss * root.zoom * es

        x: Math.round(dragging ? tx : st.fx * root.vwW)
        y: Math.round(dragging ? ty : st.fy * root.vwH)
        width: nw >= 0 ? Math.round(nw * u) : holder.childrenRect.width
        height: nh >= 0 ? Math.round(nh * u) : holder.childrenRect.height
        readonly property bool auto: eid === "player" ? root.pl.ok === true : true
        visible: (st.on && auto) || root.editing
        opacity: st.on && auto ? 1 : 0.3

        Item { id: holder }

        Rectangle {
            parent: el
            visible: root.editing
            x: -8
            y: -8
            width: el.width + 16
            height: el.height + 16
            color: "transparent"
            border { width: 2; color: Glyph.red }
            radius: 6
        }
        MouseArea {
            parent: el
            visible: root.editing
            enabled: root.editing
            x: -8
            y: -8
            width: el.width + 16
            height: el.height + 16
            z: 10
            cursorShape: Qt.SizeAllCursor
            property point p0
            property real ox
            property real oy
            onPressed: mouse => {
                p0 = mapToItem(root.vw, mouse.x, mouse.y);
                ox = el.x; oy = el.y;
                el.tx = ox; el.ty = oy;
                el.dragging = true;
            }
            onPositionChanged: mouse => {
                if (!pressed) return;
                const p = mapToItem(root.vw, mouse.x, mouse.y);
                el.tx = root.clamp(ox + p.x - p0.x, -el.width * 0.8, root.vwW - 40);
                el.ty = root.clamp(oy + p.y - p0.y, -el.height * 0.8, root.vwH - 40);
            }
            onReleased: {
                root.put(el.eid, { fx: el.tx / root.vwW, fy: el.ty / root.vwH });
                el.dragging = false;
            }
        }
        Rectangle {
            parent: el
            visible: root.editing
            z: 20
            x: el.width - 18
            y: el.height - 18
            width: 36
            height: 36
            radius: 18
            color: Glyph.red
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.SizeFDiagCursor
                property point p0
                property real s0
                onPressed: mouse => {
                    p0 = mapToItem(root.vw, mouse.x, mouse.y);
                    s0 = el.st.s;
                    el.ts = s0;
                    el.sizing = true;
                }
                onPositionChanged: mouse => {
                    if (!pressed) return;
                    const p = mapToItem(root.vw, mouse.x, mouse.y);
                    el.ts = root.clamp(s0 + (p.x - p0.x) / (Math.max(40, el.width / el.es) ), 0.3, 4);
                }
                onReleased: {
                    root.put(el.eid, { s: el.ts });
                    el.sizing = false;
                }
            }
        }
    }

    component Btn: Rectangle {
        id: btn
        property string label
        property bool on: false
        signal clicked
        width: bt.implicitWidth + 28
        height: 34
        radius: 17
        color: on ? Glyph.fg : Glyph.s2
        Lb { id: bt; anchors.centerIn: parent; px: 11; text: btn.label; color: btn.on ? Glyph.ink : Glyph.grey }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
    }

    // P
    component W: Rectangle {
        property real u: 1
        property int span: 1
        property bool round: false
        function s(v) { return Math.round(v * u); }
        width: s(span * 220 + (span - 1) * 20)
        height: s(220)
        radius: round ? height / 2 : s(40)
        color: Glyph.s1
        border { width: 1; color: Glyph.s2 }
    }
    component RingT: Rectangle {
        id: rw
        property real u: 1
        property real f
        property string value
        property string label
        property string icon
        property color on: Glyph.fg
        function s(v) { return Math.round(v * u); }
        width: s(220)
        height: s(220)
        radius: height / 2
        color: Glyph.s1
        border { width: 1; color: Glyph.s2 }
        Ring { anchors { fill: parent; margins: rw.s(12) } f: rw.f; on: rw.on; dot: Math.max(3, rw.s(6)) }
        Column {
            anchors.centerIn: parent
            Kirigami.Icon {
                visible: rw.icon !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                width: rw.s(28)
                height: visible ? width : 0
                source: rw.icon
                isMask: true
                color: Glyph.fg
            }
            Num { width: rw.s(150); fit: true; horizontalAlignment: Text.AlignHCenter; anchors.horizontalCenter: parent.horizontalCenter; text: rw.value; px: rw.s(rw.icon ? 54 : 72) }
            Lb {
                anchors.horizontalCenter: parent.horizontalCenter
                u: rw.u
                topPadding: rw.s(8)
                width: Math.min(implicitWidth, rw.s(130))
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: rw.label
            }
        }
    }
    component Stat: Column {
        property real u: 1
        property string label
        property string value
        width: Math.round(150 * u)
        Lb { u: parent.u; text: parent.label }
        Num { width: parent.width; fit: true; topPadding: lead + Math.round(6 * parent.u); text: parent.value; px: Math.round(44 * parent.u) }
    }
    component Seg: Grid {
        id: sg
        property real f: 0
        property int n: 24
        readonly property int lit: Math.round(n * Math.max(0, Math.min(1, f)))
        columns: n
        spacing: Math.max(2, Math.round(height * 0.6))
        Repeater {
            model: sg.n
            Rectangle {
                required property int index
                width: (sg.width - (sg.n - 1) * sg.spacing) / sg.n
                height: sg.height
                radius: height / 2
                color: index < sg.lit ? Glyph.fg : Glyph.s3
            }
        }
    }
    component Ctl: Item {
        id: ct
        property real u: 1
        property string icon
        property real size: 22
        property real play: 0
        signal clicked
        width: Math.round((play || size) * u * (play ? 1 : 1.3))
        height: width
        Rectangle { anchors.fill: parent; radius: width / 2; color: ct.play ? Glyph.red : "transparent" }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(ct.size * ct.u)
            height: width
            source: ct.icon
            isMask: true
            color: ct.play ? "#FFFFFF" : Glyph.grey
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ct.clicked() }
    }
}
