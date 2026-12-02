import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami

// V
Window {
    id: win

    property var host
    visible: false
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    title: "Glyph Clip"
    function present() { query.text = ""; filter = 0; sel = 0; visible = true; showFullScreen(); raise(); requestActivate(); query.forceActiveFocus(); }
    function dismiss() { visible = false; }

    readonly property real u: Math.max(0.6, Math.min(width / 1920, height / 1080))
    function s(v) { return Math.round(v * u); }

    property int filter: 0
    property int sel: 0
    readonly property var filters: ["all", "text", "links", "code"]

    function kind(t) {
        if (/^https?:\/\/\S+$/i.test(t.trim())) return "link";
        if (/^#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(t.trim())) return "color";
        if (/[{};]|=>|\$\(|^\s*(git|sudo|cd|ls|npm|pip|cargo|make|systemctl|qdbus\w*)\s/m.test(t)) return "code";
        return "text";
    }
    readonly property var rows: {
        const q = query.text.toLowerCase(), f = filters[filter], out = [];
        const src = host ? host.items : [];
        for (let i = 0; i < src.length; i++) {
            const k = kind(src[i]);
            if (f === "text" && k !== "text") continue;
            if (f === "links" && k !== "link") continue;
            if (f === "code" && k !== "code") continue;
            if (q && src[i].toLowerCase().indexOf(q) < 0) continue;
            out.push({ t: src[i], k: k });
        }
        return out;
    }
    onRowsChanged: sel = Math.min(sel, Math.max(0, rows.length - 1))
    function pad(n) { return String(n).padStart(2, "0"); }

    Item {
        id: ov
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) win.host.close();
            else if (e.key === Qt.Key_Down) win.sel = Math.min(win.sel + 1, win.rows.length - 1);
            else if (e.key === Qt.Key_Up) win.sel = Math.max(0, win.sel - 1);
            else if (e.key === Qt.Key_Tab) win.filter = (win.filter + 1) % 4;
            else if (e.key === Qt.Key_Backtab) win.filter = (win.filter + 3) % 4;
            else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && win.rows.length > 0) win.host.copy(win.rows[win.sel].t);
            else if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) win.host.clearAll();
            else return;
            e.accepted = true;
        }
        Rectangle { anchors.fill: parent; color: Glyph.fade(Glyph.bg, 0.72) }
        MouseArea { anchors.fill: parent; onClicked: win.host.close() }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: win.s(1160); height: win.s(640)
            radius: win.s(56)
            color: Glyph.s1
            border { width: 1; color: Glyph.s2 }
            MouseArea { anchors.fill: parent }

            Rectangle {
                id: bar
                x: win.s(36); y: win.s(32)
                width: parent.width - win.s(72); height: win.s(70); radius: height / 2
                color: Glyph.s2
                Kirigami.Icon { x: win.s(26); anchors.verticalCenter: parent.verticalCenter; width: win.s(24); height: width; source: "search-symbolic"; isMask: true; color: Glyph.grey }
                TextInput {
                    id: query
                    x: win.s(66); width: parent.width - win.s(66) - filt.width - win.s(40)
                    anchors.verticalCenter: parent.verticalCenter
                    color: Glyph.fg; selectionColor: Glyph.fg; selectedTextColor: Glyph.ink
                    font { family: Glyph.ui; pixelSize: win.s(26) }
                    cursorDelegate: Rectangle { width: 2; color: Glyph.red }
                    clip: true
                    onTextChanged: win.sel = 0
                    Text { visible: !query.text; text: "Search clipboard"; color: Glyph.grey; font: query.font }
                }
                Row {
                    id: filt
                    anchors { right: parent.right; rightMargin: win.s(14); verticalCenter: parent.verticalCenter }
                    Repeater {
                        model: win.filters
                        Rectangle {
                            required property string modelData
                            required property int index
                            width: pl.implicitWidth + win.s(36); height: win.s(48); radius: height / 2
                            color: win.filter === index ? Glyph.fg : "transparent"
                            Lb { id: pl; anchors.centerIn: parent; text: parent.modelData; u: win.u; color: win.filter === index ? Glyph.ink : Glyph.grey }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.filter = index }
                        }
                    }
                }
            }

            Row {
                x: win.s(44); y: bar.y + bar.height + win.s(30); spacing: win.s(14)
                Num { text: win.rows.length; px: 30 * win.u }
                Lb { anchors.baseline: parent.children[0].baseline; u: win.u; text: win.rows.length === 1 ? "entry" : "entries" }
            }
            ListView {
                id: list
                x: win.s(36); y: bar.y + bar.height + win.s(96)
                width: win.s(620); height: panel.height - y - win.s(40)
                clip: true; interactive: false; spacing: win.s(8)
                model: win.rows
                currentIndex: win.sel
                highlightFollowsCurrentItem: true; highlightMoveDuration: 0
                delegate: Rectangle {
                    id: r
                    required property var modelData
                    required property int index
                    readonly property bool on: win.sel === index
                    width: list.width; height: win.s(78); radius: height / 2
                    color: on ? Glyph.fg : "transparent"
                    Rectangle {
                        x: win.s(10); anchors.verticalCenter: parent.verticalCenter
                        width: win.s(60); height: width; radius: width / 2
                        color: r.modelData.k === "color" ? r.modelData.t.trim() : (r.on ? Glyph.s3 : Glyph.s2)
                        Kirigami.Icon {
                            visible: r.modelData.k !== "color"
                            anchors.centerIn: parent; width: win.s(28); height: width; isMask: true
                            color: r.on ? Glyph.fg : Glyph.grey
                            source: r.modelData.k === "link" ? "link-symbolic" : r.modelData.k === "code" ? "code-context-symbolic" : "format-justify-left-symbolic"
                        }
                    }
                    Column {
                        x: win.s(88); anchors.verticalCenter: parent.verticalCenter; width: parent.width - win.s(88) - win.s(90)
                        Text { width: parent.width; elide: Text.ElideRight; maximumLineCount: 1; text: r.modelData.t.replace(/\s+/g, " ").trim(); color: r.on ? Glyph.ink : Glyph.fg; renderType: Text.NativeRendering; font { family: Glyph.ui; pixelSize: win.s(22) } }
                        Lb { text: r.modelData.k; u: win.u; px: 10; color: r.on ? Glyph.grey : Glyph.mute }
                    }
                    Num { anchors { right: parent.right; rightMargin: win.s(26); verticalCenter: parent.verticalCenter } text: win.pad(r.index + 1); px: 24 * win.u; color: r.on ? Glyph.ink : Glyph.s3 }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: win.sel = r.index; onClicked: win.host.copy(r.modelData.t) }
                }
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            }

            Rectangle {
                id: prev
                x: list.x + list.width + win.s(30); y: list.y - win.s(30)
                width: panel.width - x - win.s(36); height: panel.height - y - win.s(36); radius: win.s(44)
                color: Glyph.s2
                readonly property var cur: win.rows.length > 0 ? win.rows[win.sel] : null
                Lb { x: win.s(34); y: win.s(34); u: win.u; text: prev.cur ? prev.cur.k + " · " + (win.sel + 1) + " of " + win.rows.length : "empty" }
                Rectangle {
                    visible: prev.cur && prev.cur.k === "color"
                    anchors.centerIn: parent; width: win.s(200); height: width; radius: width / 2
                    color: prev.cur && prev.cur.k === "color" ? prev.cur.t.trim() : "transparent"
                }
                Text {
                    visible: prev.cur && prev.cur.k !== "color"
                    x: win.s(34); y: win.s(80); width: parent.width - win.s(68); height: parent.height - win.s(170)
                    wrapMode: Text.Wrap; elide: Text.ElideRight; clip: true
                    text: prev.cur ? prev.cur.t : ""
                    color: Glyph.fg; renderType: Text.NativeRendering
                    font { family: prev.cur && prev.cur.k === "code" ? Glyph.mono : Glyph.ui; pixelSize: win.s(22) }
                }
                Row {
                    x: win.s(34); anchors { bottom: parent.bottom; bottomMargin: win.s(30) } spacing: win.s(14)
                    Num { text: prev.cur ? (prev.cur.k === "color" ? prev.cur.t.trim() : prev.cur.t.length) : ""; px: 30 * win.u }
                    Lb { anchors.baseline: parent.children[0].baseline; u: win.u; text: prev.cur && prev.cur.k !== "color" ? "chars" : "" }
                }
            }
        }

        Row {
            anchors { horizontalCenter: parent.horizontalCenter; top: panel.bottom; topMargin: win.s(34) }
            spacing: win.s(34)
            Lb { u: win.u; text: "↑↓ select" }
            Lb { u: win.u; text: "↵ copy" }
            Lb { u: win.u; text: "tab filter" }
            Lb { u: win.u; text: "⇧del clear all" }
            Lb { u: win.u; text: "esc close" }
        }
    }
}
