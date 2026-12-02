pragma Singleton

import QtQuick
import org.kde.kirigami as Kirigami

// N
Item {
    id: root

    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false
    readonly property color base: Kirigami.Theme.backgroundColor
    readonly property bool light: (base.r * 0.299 + base.g * 0.587 + base.b * 0.114) > 0.5

    readonly property color bg: light ? "#E9E9E9" : "#000000"
    readonly property color s1: light ? "#FFFFFF" : "#0E0E0E"
    readonly property color s2: light ? "#F1F1F1" : "#1A1A1A"
    readonly property color s3: light ? "#D9D9D9" : "#2A2A2A"
    readonly property color mute: light ? "#B8B8B8" : "#4A4A4A"
    readonly property color grey: light ? "#6E6E6E" : "#8C8C8C"
    readonly property color fg: light ? "#0B0B0B" : "#F2F2F2"
    readonly property color ink: light ? "#FFFFFF" : "#000000"
    readonly property color red: "#D71921"

    readonly property string dot: "Doto"
    readonly property string ui: "Space Grotesk"
    readonly property string mono: "Space Mono"

    readonly property var glide: [0.25, 1, 0.5, 1, 1, 1]
    readonly property int t: 350

    function fade(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function hex(c) { return c.toString().slice(1, 7).toUpperCase(); }

    readonly property var nf: ["JetBrainsMono Nerd Font", "JetBrainsMono NF", "JetBrainsMono Nerd Font Mono", "JetBrainsMonoNL Nerd Font", "Symbols Nerd Font", "Symbols Nerd Font Mono"]
    readonly property string nfFamily: {
        try { const all = Qt.fontFamilies(); for (let i = 0; i < nf.length; i++) if (all.indexOf(nf[i]) >= 0) return nf[i]; } catch (e) { }
        return nf[0];
    }
}
