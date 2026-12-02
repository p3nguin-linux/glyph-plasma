import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

// Q
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property string script: Qt.resolvedUrl("../code/quick.sh").toString().replace("file://", "")
    function sq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function sh(args) { return "sh " + sq(script) + " " + args; }

    property var win: null
    property bool shown: false
    property string pick: ""

    // E
    property bool wifiOn: false
    property bool wifiConn: false
    property string net: ""
    property bool btOn: false
    property string btDev: ""
    property string btAdapter: ""
    property string btBusy: ""
    property bool vpnAddOpen: false
    property string vpnMsg: ""
    property real vol: 0
    property bool muted: false
    property bool micMuted: false
    property real bri: -1
    property string briv: ""
    property string brip: ""
    property real brimax: 0
    property string qdbus: ""
    property bool night: false
    property int ntemp: 4500
    property bool caffeine: false
    property bool vpn: false
    property bool game: false
    property string profile: ""
    readonly property bool air: !wifiOn && !btOn
    property var wifiList: []
    property var btList: []
    property var vpnList: []
    property string vpnBusy: ""
    property string connecting: ""
    property var ask: null
    property string err: ""
    property string recArea: "region"

    Loader { id: notesLoader; source: "NotesBackend.qml" }
    readonly property var notes: notesLoader.item
    Loader { id: playerLoader; source: "PlayerNative.qml" }
    readonly property var player: playerLoader.item

    property string kbd: ""
    Exec { id: kb; onResult: (cmd, out) => { let l = out.trim().toLowerCase().split(/[\s(]/)[0]; if (l === "us" || l === "gb") l = "en"; root.kbd = /^[a-z]{2,3}$/.test(l) ? l.toUpperCase() : ""; } }
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: 20000
            onTriggered: kb.run("Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus); l=$($Q org.kde.keyboard /Layouts org.kde.KeyboardLayouts.getCurrentLayout 2>/dev/null); case $l in ??|???) ;; *) l=$(kreadconfig6 --file kxkbrc --group Layout --key LayoutList 2>/dev/null | cut -d, -f1) ;; esac; echo $l") }
    P5Support.DataSource { id: pm; engine: "powermanagement"; connectedSources: ["Battery", "AC Adapter"] }
    readonly property bool hasBat: !!(pm.data["Battery"] && pm.data["Battery"]["Has Battery"])
    readonly property real batPct: pm.data["Battery"] && pm.data["Battery"]["Percent"] !== undefined ? Number(pm.data["Battery"]["Percent"]) : 0
    readonly property bool onAc: !!(pm.data["AC Adapter"] && pm.data["AC Adapter"]["Plugged in"])
    readonly property bool charging: !!(pm.data["Battery"] && pm.data["Battery"]["State"] === "Charging")
    readonly property bool batLow: hasBat && !onAc && batPct < 15
    property var profiles: ["power-saver", "balanced", "performance"]
    function nextProfile() { const i = profiles.indexOf(profile); setProfile(profiles[(i + 1) % profiles.length]); }

    Exec { id: poll; onResult: (cmd, out) => root.apply(out) }
    Exec { id: runner; onResult: (cmd, out) => pollSoon.restart() }
    Exec { id: fast }
    Exec { id: lists; onResult: (cmd, out) => root.parseList(cmd, out) }
    Exec { id: conn; onResult: (cmd, out) => root.connDone(out) }

    function apply(out) {
        const m = {};
        out.split("\n").forEach(l => { const i = l.indexOf("="); if (i > 0) m[l.slice(0, i)] = l.slice(i + 1).trim(); });
        if (m.wifi !== undefined) wifiOn = m.wifi === "enabled";
        if (m.conn !== undefined) wifiConn = m.conn === "1";
        if (m.net !== undefined) net = m.net;
        if (m.btj !== undefined) applyBt(m.btj);
        if (m.vol !== undefined && !volHold.running) vol = Math.max(0, Math.min(1, (parseInt(m.vol) || 0) / 100));
        if (m.muted !== undefined) muted = m.muted === "1";
        if (m.mic !== undefined) micMuted = m.mic === "1";
        if (m.briv !== undefined) {
            briv = m.briv; brip = m.brip || ""; brimax = parseInt(m.brimax) || 0; qdbus = m.qd || "";
            if (!briHold.running) bri = m.bri ? Math.max(0, Math.min(1, parseInt(m.bri) / 100)) : -1;
        }
        if (m.night !== undefined) night = m.night === "true";
        if (m.ntemp !== undefined) ntemp = parseInt(m.ntemp) || 4500;
        if (m.caffeine !== undefined) caffeine = m.caffeine === "1";
        if (m.vpn !== undefined) vpn = m.vpn === "1";
        if (m.game !== undefined) game = m.game === "1";
        if (m.profile !== undefined) profile = m.profile;
        if (m.profiles) { const a = ["power-saver", "balanced", "performance"].filter(x => m.profiles.split(",").indexOf(x) >= 0); if (a.length > 1) profiles = a; }
    }
    property string _btj: ""
    property string _wifiKey: ""
    function applyBt(j) {
        if (j === _btj) return;
        _btj = j;
        let r = null;
        try { r = JSON.parse(j).data[0]; } catch (e) { return; }
        let ad = "", pw = false, cur = "";
        const devs = [];
        for (const path in r) {
            const f = r[path];
            if (f["org.bluez.Adapter1"]) { ad = path; pw = f["org.bluez.Adapter1"].Powered.data === true; }
            const d = f["org.bluez.Device1"];
            if (d) {
                const name = d.Alias ? d.Alias.data : (d.Name ? d.Name.data : "");
                const mac = d.Address ? d.Address.data : "";
                if (!name || name === mac.replace(/:/g, "-")) continue;
                const e = { id: path, title: name, on: d.Connected ? d.Connected.data === true : false, paired: d.Paired ? d.Paired.data === true : false, icon: d.Icon ? d.Icon.data : "" };
                if (e.on && !cur) cur = name;
                devs.push(e);
            }
        }
        if (ad) btAdapter = ad;
        btOn = pw;
        btDev = cur;
        btList = devs.sort((a, b) => (b.on - a.on) || (b.paired - a.paired)).slice(0, 12);
    }
    function refresh() { poll.run(sh("poll")); }
    function refreshFast() { poll.run(sh("pollfast")); }
    property int tick: 0
    function act(args) { runner.run(sh(args)); }

    Timer { id: pollSoon; interval: 700; onTriggered: root.refresh() }
    Timer { interval: 30000; running: !root.shown; repeat: true; triggeredOnStart: true; onTriggered: poll.run(root.sh("icon")) }
    Timer { interval: 3000; running: root.shown; repeat: true; onTriggered: { root.tick = (root.tick + 1) % 4; if (root.tick === 0) root.refresh(); else root.refreshFast(); } }
    Timer {
        interval: 5000; running: root.shown && root.pick !== "" && !root.ask; repeat: true
        onTriggered: { if (root.pick === "wifi") root.loadWifi(); else if (root.pick === "bt") root.loadBt(); else if (root.pick === "vpn") root.loadVpn(); }
    }

    // W
    function loadWifi() { lists.run(sh("wifilist")); }
    function loadBt() { lists.run(sh("btlist")); }
    function loadVpn() { lists.run(sh("vpnlist")); }
    function parseList(cmd, out) {
        const lines = out.split("\n").filter(l => l.length);
        if (cmd.indexOf(" wifilist") >= 0) {
            const saved = {};
            const best = {};
            lines.filter(l => l.indexOf("S|") === 0).forEach(l => { const p = l.split("|"); saved[p.slice(1, -1).join("|")] = p[p.length - 1] === "1"; });
            lines.filter(l => l.indexOf("S|") !== 0).forEach(l => {
                const p = l.split(":");
                if (p.length < 4) return;
                const ssid = p.slice(3).join(":").replace(/\\:/g, ":");
                if (!ssid) return;
                const e = { id: ssid, title: ssid, on: p[0] === "*", signal: parseInt(p[1]) || 0,
                            secure: p[2].length > 0 && p[2] !== "--", saved: saved[ssid] !== undefined, psk: saved[ssid] === true };
                if (!best[ssid] || e.on || (!best[ssid].on && e.signal > best[ssid].signal)) best[ssid] = e;
            });
            const nl = Object.keys(best).map(k => best[k]).sort((a, b) => (b.on - a.on) || (b.saved - a.saved) || (b.signal - a.signal));
            const key = JSON.stringify(nl);
            if (key !== _wifiKey) { _wifiKey = key; wifiList = nl; }
        } else if (cmd.indexOf(" btlist") >= 0) {
            applyBt(out.trim());
        } else if (cmd.indexOf(" btconn") >= 0 || cmd.indexOf(" btpair") >= 0) {
            btBusy = "";
            if (out.trim() !== "ok") err = "could not connect";
            refresh(); loadBt();
        } else if (cmd.indexOf(" vpnlist") >= 0) {
            vpnList = lines.map(l => { const p = l.split("|"); return { id: p[0], type: p[1], on: (p[2] || "") !== "" }; }).sort((a, b) => b.on - a.on);
            if (vpnBusy && vpnList.some(v => v.on)) vpnBusy = "";
        } else if (cmd.indexOf(" vpnimport") >= 0) {
            if (out.trim() === "ok") { vpnMsg = ""; vpnAddOpen = false; loadVpn(); }
            else vpnMsg = (out.trim().split("\n")[0].replace(/^Error: /, "") || "could not import").slice(0, 70);
        } else if (cmd.indexOf(" vpnup") >= 0 || cmd.indexOf(" vpndown") >= 0) {
            vpnBusy = ""; refresh(); loadVpn();
        } else if (cmd.indexOf(" btscan") < 0) {
            refresh();
            if (pick === "wifi") loadWifi(); else if (pick === "bt") loadBt(); else if (pick === "vpn") loadVpn();
        }
    }
    function setWifi(on) { wifiOn = on; act("wifi " + (on ? "on" : "off")); }
    function setBt(on) { _btj = ""; btOn = on; act("bt " + (on ? "on" : "off") + " " + sq(btAdapter || "/org/bluez/hci0")); }

    function wifiTap(e) {
        err = "";
        if (e.on) { lists.run(sh("disconnect " + sq(e.id))); return; }
        if (!e.secure || (e.saved && e.psk)) { connecting = e.id; conn.run(sh("connect " + sq(e.id))); return; }
        ask = e;
    }
    function submitPass(pw) {
        if (!ask || !pw) return;
        connecting = ask.id; err = "";
        conn.run(sh("connect " + sq(ask.id) + " " + sq(pw)));
    }
    function connDone(out) {
        const id = connecting;
        connecting = "";
        if (out.trim() === "ok" || /successfully activated/i.test(out)) { ask = null; err = ""; refresh(); loadWifi(); return; }
        if (/secrets|password|psk|key-mgmt|802-11/i.test(out)) { if (!ask) ask = wifiList.find(w => w.id === id) || null; err = "wrong password"; }
        else err = "could not connect";
    }
    function forgetWifi(e) { if (e.saved) lists.run(sh("forget " + sq(e.id))); }

    // B
    function btTap(e) {
        if (btBusy) return;
        btBusy = e.id; err = "";
        lists.run(sh(e.paired ? "btconn " + (e.on ? "Disconnect " : "Connect ") + sq(e.id) : "btpair " + sq(e.id)));
    }
    function btForget(e) { if (e.paired) lists.run(sh("btremove " + sq(e.id) + " " + sq(btAdapter || "/org/bluez/hci0"))); }

    // V
    function vpnUp(v) { vpnBusy = v.id; lists.run(sh("vpnup " + sq(v.id))); }
    function vpnDown() { vpn = false; lists.run(sh("vpndown")); }
    function vpnTap() {
        if (vpn) { vpnDown(); return false; }
        if (vpnList.length === 1) { vpnUp(vpnList[0]); return false; }
        return true;
    }
    function importVpn(path) { vpnMsg = ""; lists.run(sh("vpnimport " + sq(path))); }
    function vpnDelete(v) { lists.run(sh("forget " + sq(v.id))); }

    // V
    property real wantVol: 0
    property real wantBri: 0
    property bool volPend: false
    property bool briPend: false
    Timer { id: volHold; interval: 1200 }
    Timer { id: briHold; interval: 1200 }
    Timer { id: volT; interval: 40; onTriggered: if (root.volPend) root.sendVol() }
    Timer { id: briT; interval: 40; onTriggered: if (root.briPend) root.sendBri() }
    function sendVol() {
        volPend = false;
        const n = Math.round(wantVol * 100);
        fast.run((muted ? "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 2>/dev/null || pactl set-sink-mute @DEFAULT_SINK@ 0; " : "")
                 + "wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (n / 100).toFixed(2) + " 2>/dev/null || pactl set-sink-volume @DEFAULT_SINK@ " + n + "%");
        volT.restart();
    }
    function sendBri() {
        briPend = false;
        const f = Math.max(0.01, wantBri);
        let c = "";
        if (briv === "kde") c = qdbus + " org.kde.ScreenBrightness " + brip + " org.kde.ScreenBrightness.Display.SetBrightness " + Math.max(1, Math.round(f * brimax)) + " 0";
        else if (briv === "pm") c = qdbus + " org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl.setBrightness " + Math.max(1, Math.round(f * brimax));
        else if (briv === "ctl") c = "brightnessctl -q set " + Math.max(1, Math.round(f * 100)) + "%";
        if (c) fast.run(c);
        briT.restart();
    }
    function setVol(v) { vol = v; wantVol = v; volHold.restart(); if (volT.running) volPend = true; else sendVol(); if (muted) muted = false; }
    function setBri(v) { bri = v; wantBri = v; briHold.restart(); if (briT.running) briPend = true; else sendBri(); }

    // M
    function toggleNight() { night = !night; act("night " + (night ? "on" : "off")); }
    function setWarmth(t) { ntemp = t; night = true; act("nighttemp " + t); }
    function toggleAir() { const on = !air; wifiOn = !on; btOn = !on; act("air " + (on ? "on" : "off")); }
    function toggleCaffeine() { caffeine = !caffeine; act("caffeine"); }
    function toggleMic() { micMuted = !micMuted; act("mic"); }
    property bool gameDnd: false
    function toggleGame() {
        game = !game;
        if (notes) {
            if (game && !notes.dnd) { notes.toggleDnd(); gameDnd = true; }
            else if (!game && gameDnd) { notes.toggleDnd(); gameDnd = false; }
        }
        act("game " + (game ? "on" : "off"));
        Qt.callLater(function () { root.profile = game ? "performance" : root.profile; });
    }
    function toggleDark() { runner.run("plasma-apply-colorscheme " + (Glyph.light ? "Glyph" : "GlyphLight")); }
    function setProfile(p) { profile = p; act("profile " + p); }
    function record() { close(); runner.run("setsid -f spectacle -R " + recArea + " >/dev/null 2>&1"); }
    function settings() { close(); runner.run("setsid -f systemsettings >/dev/null 2>&1"); }
    function mediaCtl(w) { if (player) player.ctl(w); }

    readonly property string qd: "Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus); "
    readonly property var powerItems: [
        { label: "LOCK",   cmd: "loginctl lock-session" },
        { label: "SLEEP",  cmd: "systemctl suspend" },
        { label: "OFF",    cmd: qd + "$Q org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndShutdown || systemctl poweroff" },
        { label: "REBOOT", cmd: qd + "$Q org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndReboot || systemctl reboot" },
        { label: "EXIT",   cmd: qd + "$Q org.kde.Shutdown /Shutdown org.kde.Shutdown.logout" }
    ]
    function power(i) { close(); runner.run(powerItems[i].cmd); }

    // V
    function ensureWin() {
        if (win) return true;
        const kinds = ["OverlayWindow.qml", "OverlayDialog.qml"];
        let errs = "";
        for (let i = 0; i < kinds.length; i++) {
            const c = Qt.createComponent(Qt.resolvedUrl(kinds[i]));
            if (c.status === Component.Ready) {
                const o = c.createObject(root, { host: root });
                if (o) { win = o; return true; }
            }
            console.warn("[glyph-quick] " + kinds[i] + ": " + c.errorString());
            errs += kinds[i] + ": " + c.errorString() + "\n";
        }
        runner.run("printf '%s\\n' " + sq(errs) + " >> \"$HOME/glyph-quick.log\"; notify-send 'Glyph Quick' 'No pudo abrir el panel. Detalle en ~/glyph-quick.log' 2>/dev/null");
        return false;
    }
    Timer { running: true; interval: 6000; onTriggered: root.ensureWin() }
    function open() {
        if (!ensureWin()) return;
        tick = 0; refresh(); loadVpn();
        shown = true;
        win.present();
    }
    function close() { shown = false; if (win) win.dismiss(); }

    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
    onExpandedChanged: if (expanded) { expanded = false; if (shown) close(); else open(); }

    // B
    // B
    compactRepresentation: Item {
        id: btn
        readonly property real sc: Math.max(0.5, Math.min(2, Math.min(Screen.width / 1920, Screen.height / 1080)))
        function r(v) { return Math.round(v * sc); }
        Layout.minimumWidth: r(40)
        Layout.preferredWidth: r(40)
        Layout.minimumHeight: tray.implicitHeight + 8
        Layout.preferredHeight: Layout.minimumHeight

        Column {
            id: tray
            x: Math.round((btn.width - width) / 2)
            y: Math.round((btn.height - height) / 2)
            spacing: btn.r(20)
            Lb { visible: root.kbd !== ""; x: Math.round((parent.width - width) / 2); text: root.kbd; px: Math.max(9, btn.r(10)) }
            Icon {
                x: Math.round((parent.width - width) / 2)
                text: root.wifiOn && root.wifiConn ? "\u{F05A9}" : "\u{F05AA}"
                font.pixelSize: Math.max(15, btn.r(25))
                color: root.wifiOn && root.wifiConn ? Glyph.fg : Glyph.grey
            }
            Icon {
                x: Math.round((parent.width - width) / 2)
                text: root.btOn ? "\u{F00AF}" : "\u{F00B2}"
                font.pixelSize: Math.max(14, btn.r(22))
                color: root.btDev !== "" ? Glyph.fg : Glyph.grey
            }
            Icon {
                x: Math.round((parent.width - width) / 2)
                text: root.muted ? "\u{F075F}" : "\u{F057E}"
                font.pixelSize: Math.max(14, btn.r(22))
                WheelHandler { onWheel: e => root.setVol(Math.max(0, Math.min(1, root.vol + (e.angleDelta.y > 0 ? 0.05 : -0.05)))) }
            }
            Icon {
                x: Math.round((parent.width - width) / 2)
                readonly property bool dnd: root.notes ? root.notes.dnd : false
                text: dnd ? "\u{F009B}" : "\u{F009A}"
                font.pixelSize: Math.max(14, btn.r(22))
                color: root.notes && root.notes.model && root.notes.model.count > 0 ? Glyph.fg : Glyph.grey
            }
            Column {
                visible: root.hasBat
                x: Math.round((parent.width - width) / 2)
                spacing: btn.r(8)
                Icon { visible: root.onAc; x: Math.round((parent.width - width) / 2); text: "\u{F140B}"; font.pixelSize: Math.max(9, btn.r(14)) }
                Rectangle {
                    id: bat
                    x: Math.round((parent.width - width) / 2)
                    width: btn.r(14); height: btn.r(26); radius: width / 2
                    color: "transparent"
                    border { width: Math.max(1, btn.sc * 1.5); color: Glyph.grey }
                    property real phase: 0
                    Timer { running: root.charging; interval: 50; repeat: true; onTriggered: bat.phase = (bat.phase + 0.05) % 2.2; onRunningChanged: bat.phase = 0 }
                    Rectangle {
                        readonly property real pad: Math.max(2, btn.r(3))
                        x: pad
                        y: parent.height - pad - height
                        width: parent.width - 2 * pad
                        height: (parent.height - 2 * pad) * Math.max(0, Math.min(1, root.batPct / 100))
                        radius: Math.min(width, height) / 2
                        color: root.batLow ? Glyph.red : Glyph.fg
                        opacity: root.charging ? 0.675 + 0.325 * Math.cos(bat.phase * Math.PI / 1.1) : 1
                    }
                }
                Lb { width: btn.r(28); horizontalAlignment: Text.AlignHCenter; x: Math.round((parent.width - width) / 2); text: Math.round(root.batPct); px: Math.max(9, btn.r(10)) }
            }
            Item {
                visible: root.profile !== ""
                x: Math.round((parent.width - width) / 2)
                width: btn.r(40); height: btn.r(22)
                Row {
                    anchors.centerIn: parent
                    spacing: Math.max(1, btn.r(2))
                    Repeater {
                        model: root.profiles.length
                        Rectangle {
                            required property int index
                            anchors.bottom: parent.bottom
                            width: Math.max(2, btn.r(3)); height: btn.r(5) + index * Math.max(2, btn.r(3)); radius: width / 2
                            color: index <= root.profiles.indexOf(root.profile) ? Glyph.fg : Glyph.s3
                        }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.nextProfile() }
            }
        }
        MouseArea {
            anchors.fill: tray
            z: -1
            cursorShape: Qt.PointingHandCursor
            onClicked: root.shown ? root.close() : root.open()
        }
    }
}
