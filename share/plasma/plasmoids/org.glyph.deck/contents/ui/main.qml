import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager

// D
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property var win: null
    property bool fullscreenActive: false
    property var wx: ({ ok: false, days: [] })
    property double wxAt: 0

    property var loc: ({ manual: false })
    property bool locReady: false
    readonly property string locFile: "\"$HOME/.config/glyph/deck-location\""
    function sq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    Exec {
        id: io
        onResult: (cmd, out) => {
            if (cmd.indexOf("cat ") !== 0) return;
            const p = out.split(",");
            if (p.length >= 3 && isFinite(parseFloat(p[0])) && isFinite(parseFloat(p[1])))
                root.loc = { manual: true, lat: parseFloat(p[0]), lon: parseFloat(p[1]), name: p.slice(2).join(",") };
            root.locReady = true;
            if (root.win && root.win.opened) root.fetchWeather();
        }
    }
    function setLocation(lat, lon, name) {
        loc = { manual: true, lat: lat, lon: lon, name: name };
        io.run("mkdir -p \"$HOME/.config/glyph\"; printf '%s\\n' " + sq(lat + "," + lon + "," + name) + " > " + locFile);
        wxAt = 0; fetchWeather();
    }
    function autoLocation() {
        loc = { manual: false };
        io.run("rm -f " + locFile);
        wxAt = 0; fetchWeather();
    }

    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.ActivityInfo { id: act }
    TaskManager.TasksModel {
        id: flat
        virtualDesktop: vdi.currentDesktop
        activity: act.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
        filterNotMinimized: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    function checkFull() {
        let f = false;
        try {
            for (let i = 0; i < flat.count && !f; i++) {
                const ix = flat.index(i, 0);
                if (flat.data(ix, TaskManager.AbstractTasksModel.IsActive) === true && flat.data(ix, TaskManager.AbstractTasksModel.IsFullScreen) === true) f = true;
            }
        } catch (e) { }
        fullscreenActive = f;
    }
    Connections {
        target: flat
        function onCountChanged() { root.checkFull(); }
        function onDataChanged(topLeft, bottomRight, roles) {
            if (roles && roles.length > 0 && roles.every(r => r === Qt.DisplayRole || r === Qt.DecorationRole)) return;
            root.checkFull();
        }
    }

    function fetchWeather() {
        if (!locReady || Date.now() - wxAt < 900000) return;
        wxAt = Date.now();
        function go(lat, lon, place) {
            const x = new XMLHttpRequest();
            x.onreadystatechange = function () {
                if (x.readyState !== 4) return;
                if (x.status !== 200) { root.wxAt = 0; return; }
                try {
                    const j = JSON.parse(x.responseText), d = j.daily, days = [];
                    for (let i = 1; i < d.time.length && i < 5; i++) days.push({ code: d.weather_code[i], max: d.temperature_2m_max[i], min: d.temperature_2m_min[i] });
                    root.wx = { ok: true, temp: j.current.temperature_2m, feels: j.current.apparent_temperature, wind: j.current.wind_speed_10m,
                                code: j.current.weather_code, day: j.current.is_day === 1, place: place || "", rise: new Date(d.sunrise[0]), set: new Date(d.sunset[0]), days: days };
                } catch (e) { root.wxAt = 0; }
            };
            x.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
                + "&current=temperature_2m,apparent_temperature,wind_speed_10m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset"
                + "&wind_speed_unit=ms&timezone=auto&forecast_days=5");
            x.send();
        }
        if (loc.manual) { go(loc.lat, loc.lon, loc.name); return; }
        const y = new XMLHttpRequest();
        y.onreadystatechange = function () {
            if (y.readyState !== 4) return;
            if (y.status !== 200) { root.wxAt = 0; return; }
            try {
                const j = JSON.parse(y.responseText), p = String(j.loc).split(",");
                if (p.length === 2) go(p[0], p[1], j.city || ""); else root.wxAt = 0;
            } catch (e) { root.wxAt = 0; }
        };
        y.open("GET", "https://ipinfo.io/json");
        y.send();
    }
    function wxName(c) {
        return c === 0 ? "clear" : c <= 2 ? "partly cloudy" : c === 3 ? "overcast" : c <= 48 ? "fog" : c <= 57 ? "drizzle"
             : c <= 67 ? "rain" : c <= 77 ? "snow" : c <= 82 ? "showers" : c <= 86 ? "snow showers" : "storm";
    }
    function wxIcon(c, day) {
        const n = !day;
        if (c === 0) return n ? "weather-clear-night-symbolic" : "weather-clear-symbolic";
        if (c <= 2) return n ? "weather-few-clouds-night-symbolic" : "weather-few-clouds-symbolic";
        if (c === 3) return "weather-overcast-symbolic";
        if (c <= 48) return "weather-fog-symbolic";
        if (c <= 57) return "weather-showers-scattered-symbolic";
        if (c <= 67) return "weather-showers-symbolic";
        if (c <= 77) return "weather-snow-symbolic";
        if (c <= 82) return "weather-showers-symbolic";
        if (c <= 86) return "weather-snow-scattered-symbolic";
        return "weather-storm-symbolic";
    }

    Component.onCompleted: {
        io.run("cat " + locFile + " 2>/dev/null");
        checkFull();
        const c = Qt.createComponent(Qt.resolvedUrl("DeckWindow.qml"));
        if (c.status === Component.Ready) win = c.createObject(root, { host: root });
        else console.warn("[glyph-deck] " + c.errorString());
    }

    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
    onExpandedChanged: if (expanded) { expanded = false; if (win) win.toggle(); }

    compactRepresentation: Item {
        Layout.minimumWidth: 1
        Layout.preferredWidth: 1
        Layout.minimumHeight: 1
        Layout.preferredHeight: 1
    }
}
