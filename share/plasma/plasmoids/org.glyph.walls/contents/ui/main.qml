import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// W
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property var win: null
    property bool shown: false
    property var files: []
    property var state: ({ path: "", look: 0, pitch: 10, bright: 85 })
    readonly property string stateFile: "\"$HOME/.config/glyph/wall-state\""
    function sq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }

    Exec {
        id: io
        onResult: (cmd, out) => {
            if (cmd.indexOf("current-wall") >= 0) {
                const st = { path: "", look: 0, pitch: 10, bright: 85 };
                out.split("\n").forEach(l => {
                    const i = l.indexOf("="); if (i < 0) return;
                    const k = l.slice(0, i), v = l.slice(i + 1);
                    if (k === "Image") st.path = v.replace(/^file:\/\//, "");
                    else if (k === "Look") st.look = parseInt(v) || 0;
                    else if (k === "Pitch") st.pitch = parseInt(v) || 10;
                    else if (k === "Bright") st.bright = parseInt(v) || 85;
                });
                root.state = st;
                root.scan();
            } else if (cmd.indexOf("shopt") >= 0) {
                let f = out.length ? out.split("\n").filter(x => x.length > 0) : [];
                if (root.state.path && f.indexOf(root.state.path) < 0) f.push(root.state.path);
                root.files = f.sort();
                root.reveal();
            }
        }
    }
    function scan() {
        io.run("bash -c " + sq("shopt -s nullglob nocaseglob; mkdir -p \"$HOME/Wallpapers\"; "
            + "for f in \"$HOME\"/Wallpapers/*.{jpg,jpeg,png,webp,bmp,gif,tif,tiff,svg,avif}; do printf '%s\\n' \"$f\"; done"));
    }
    function reveal() { if (shown && win && !win.visible) win.present(); }
    Timer { id: late; interval: 800; onTriggered: root.reveal() }
    function open() {
        if (!win) {
            const c = Qt.createComponent(Qt.resolvedUrl("WallsWindow.qml"));
            if (c.status !== Component.Ready) { console.warn("[glyph-walls] " + c.errorString()); return; }
            win = c.createObject(root, { host: root });
        }
        shown = true;
        late.restart();
        io.run("bash -c " + sq("# current-wall\nf=\"$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc\"; "
            + "o=$(awk '/^\\[/{s=($0 ~ /\\[Wallpaper\\]\\[org\\.glyph\\.wallpaper\\]\\[General\\]/)} s && /^(Image|Look|Pitch|Bright)=/{print}' \"$f\" 2>/dev/null); "
            + "if [ -n \"$o\" ]; then printf '%s\\n' \"$o\"; "
            + "elif IFS=$'\\t' read -r p l pi b < \"$HOME/.config/glyph/wall-state\" 2>/dev/null; then printf 'Image=%s\\nLook=%s\\nPitch=%s\\nBright=%s\\n' \"$p\" \"$l\" \"$pi\" \"$b\"; fi"));
    }
    function close() { shown = false; if (win) win.dismiss(); }

    function apply(path, look, pitch, bright) {
        state = { path: path, look: look, pitch: pitch, bright: bright };
        const js = "var X='org.glyph.wallpaper',ds=desktops();for(var i=0;i<ds.length;i++){var d=ds[i];"
            + "if(d.wallpaperPlugin!==X)d.wallpaperPlugin=X;"
            + "d.currentConfigGroup=['Wallpaper',X,'General'];"
            + "d.writeConfig('Image'," + JSON.stringify(path) + ");d.writeConfig('Look'," + look + ");"
            + "d.writeConfig('Pitch'," + pitch + ");d.writeConfig('Bright'," + bright + ");}";
        io.run("mkdir -p \"$HOME/.config/glyph\"; printf '%s\\t%s\\t%s\\t%s\\n' " + sq(path) + " " + look + " " + pitch + " " + bright + " > " + stateFile
            + "; Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus); $Q org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript " + sq(js));
        close();
    }

    fullRepresentation: Item { implicitWidth: 1; implicitHeight: 1 }
    onExpandedChanged: if (expanded) { expanded = false; if (shown) close(); else open(); }
    compactRepresentation: Item {
        Layout.minimumWidth: 1; Layout.preferredWidth: 1
        Layout.minimumHeight: 1; Layout.preferredHeight: 1
    }
}
