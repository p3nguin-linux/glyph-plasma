import QtQuick
import org.kde.kirigami as Kirigami

// P
Item {
    id: root
    property var host
    readonly property var hs: host
    readonly property int barW: 78
    property real t: hs && hs.shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
    property string pick: ""
    function toggle(k) { pick = pick === k ? "" : k; }
    onPickChanged: {
        hs.pick = pick;
        hs.ask = null; hs.err = ""; hs.vpnAddOpen = false; hs.vpnMsg = "";
        if (pick === "wifi") hs.loadWifi(); else if (pick === "bt") { hs.loadBt(); hs.act("btscan"); } else if (pick === "vpn") hs.loadVpn();
    }
    Connections { target: root.hs; function onShownChanged() { if (root.hs.shown) root.forceActiveFocus(); else root.pick = ""; } }

    property date now: new Date()
    Timer { interval: 1000; running: root.hs && root.hs.shown; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    focus: true
    Keys.onEscapePressed: hs.close()

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.35 * root.t
        MouseArea { anchors.fill: parent; onClicked: root.hs.close() } }

    Rectangle {
        id: panel
        x: root.barW - 24 * (1 - root.t)
        anchors { bottom: parent.bottom; bottomMargin: 14 }
        width: 470
        height: Math.min(col.height + 44, root.height - 28)
        opacity: root.t
        radius: 36
        color: Glyph.s1
        border { width: 1; color: Glyph.s2 }
        MouseArea { anchors.fill: parent }

        Flickable {
            id: flick
            anchors { fill: parent; topMargin: 10; bottomMargin: 10 }
            contentWidth: width
            contentHeight: col.height + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            interactive: contentHeight > height + 1

        Column {
            id: col
            x: 22
            y: 12
            width: panel.width - 44
            spacing: 16

            // C
            Item {
                width: parent.width
                height: 54
                Row {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Num { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(root.now, "hh:mm"); px: 44 }
                    Lb { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(root.now, "ddd d MMM") }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    spacing: 14
                    Round { glyph: "\u{F0493}"; onClicked: root.hs.settings() }
                    Round { glyph: "\u{F0425}"; lit: root.pick === "power"; onClicked: root.toggle("power") }
                }
            }

            // M
            Row {
                visible: root.pick === "power"
                width: parent.width
                spacing: 8
                Repeater {
                    model: root.hs ? root.hs.powerItems : []
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: (col.width - 32) / 5
                        height: 54
                        radius: 27
                        color: pa.containsMouse ? Glyph.fg : Glyph.s2
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Lb { anchors.centerIn: parent; text: parent.modelData.label; px: 11; color: pa.containsMouse ? Glyph.ink : Glyph.fg }
                        MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.hs.power(parent.index) }
                    }
                }
            }

            // W
            Row {
                width: parent.width
                spacing: 12
                Pill {
                    on: root.hs.wifiOn
                    glyph: on ? "\u{F05A9}" : "\u{F05AA}"
                    name: "Wi-Fi"
                    sub: !on ? "off" : (root.hs.net || "no network")
                    picked: root.pick === "wifi"
                    onClicked: root.hs.setWifi(!root.hs.wifiOn)
                    onMenu: root.toggle("wifi")
                }
                Pill {
                    on: root.hs.btOn
                    glyph: on ? "\u{F00AF}" : "\u{F00B2}"
                    name: "Bluetooth"
                    sub: !on ? "off" : (root.hs.btDev || "on")
                    picked: root.pick === "bt"
                    onClicked: root.hs.setBt(!root.hs.btOn)
                    onMenu: root.toggle("bt")
                }
            }

            // L
            Sheet {
                id: picker
                visible: root.pick === "wifi" || root.pick === "bt"
                readonly property bool isWifi: root.pick === "wifi"
                readonly property bool isOn: isWifi ? root.hs.wifiOn : root.hs.btOn
                readonly property var rows: !isOn ? [] : (isWifi ? (root.hs.ask ? [root.hs.ask] : root.hs.wifiList.slice(0, 6)) : root.hs.btList.slice(0, 6))

                Item {
                    width: parent.width
                    height: 24
                    Lb {
                        x: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: !picker.isOn ? (picker.isWifi ? "wi-fi · off" : "bluetooth · off")
                            : root.hs.ask ? "password" : picker.isWifi ? "networks · " + root.hs.wifiList.length : "devices · " + root.hs.btList.length
                    }
                    Lb {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        rightPadding: 4
                        width: Math.min(implicitWidth, parent.width * 0.6)
                        elide: Text.ElideRight
                        visible: !!root.hs.err || (picker.isWifi && !!root.hs.ask)
                        text: root.hs.err || "cancel"
                        color: root.hs.err ? Glyph.red : Glyph.fg
                        TapHandler { onTapped: { root.hs.err = ""; root.hs.ask = null; } }
                    }
                }
                Repeater {
                    model: picker.rows
                    Entry {
                        required property var modelData
                        width: parent.width
                        glyph: picker.isWifi ? root.bars(modelData) : root.btIcon(modelData.icon)
                        title: modelData.title
                        on: modelData.on
                        busy: picker.isWifi ? root.hs.connecting === modelData.id : root.hs.btBusy === modelData.id
                        sub: picker.isWifi
                            ? (modelData.on ? "connected" : busy ? "connecting" : modelData.saved ? "saved" : modelData.secure ? "secured" : "open") + " · " + modelData.signal + "%"
                            : (busy ? (modelData.paired ? "connecting" : "pairing") : modelData.on ? "connected" : modelData.paired ? "paired" : "pair")
                        onTapped: picker.isWifi ? root.hs.wifiTap(modelData) : root.hs.btTap(modelData)
                        onForget: picker.isWifi ? root.hs.forgetWifi(modelData) : root.hs.btForget(modelData)
                    }
                }
                Rectangle {
                    visible: picker.isWifi && !!root.hs.ask
                    width: parent.width
                    height: 56
                    radius: 28
                    color: Glyph.s1
                    border { width: 1; color: Glyph.s3 }
                    onVisibleChanged: if (visible) { pw.text = ""; pw.forceActiveFocus(); } else root.forceActiveFocus()
                    TextInput {
                        id: pw
                        anchors { left: parent.left; leftMargin: 22; right: go.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        echoMode: TextInput.Password
                        passwordCharacter: "\u2022"
                        font { family: Glyph.mono; pixelSize: 16; letterSpacing: 2 }
                        color: Glyph.fg
                        selectionColor: Glyph.fg
                        selectedTextColor: Glyph.ink
                        clip: true
                        onAccepted: go.send()
                        Lb { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: "enter password"; color: Glyph.mute }
                    }
                    Rectangle {
                        id: go
                        function send() { if (pw.text) { root.hs.submitPass(pw.text); pw.text = ""; } }
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        width: 44; height: 44; radius: 22
                        color: pw.text ? Glyph.fg : Glyph.s3
                        Icon { anchors.centerIn: parent; text: "\u{F0054}"; color: pw.text ? Glyph.ink : Glyph.grey }
                        TapHandler { onTapped: go.send() }
                    }
                }
                Lb {
                    visible: picker.isOn && !root.hs.ask && picker.rows.length === 0
                    x: 4; topPadding: 4; bottomPadding: 4
                    text: picker.isWifi ? "scanning…" : "nothing nearby"
                }
            }

            // M
            Grid {
                width: parent.width
                columns: 4
                rowSpacing: 14
                Tile { visible: !!root.hs.notes; glyph: "\u{F009B}"; name: "dnd"; on: root.hs.notes ? root.hs.notes.dnd : false; onClicked: root.hs.notes.toggleDnd() }
                Tile { glyph: "\u{F0594}"; name: "night"; on: root.hs.night; hasMenu: true; picked: root.pick === "night"; onClicked: root.hs.toggleNight(); onMenu: root.toggle("night") }
                Tile { glyph: "\u{F001D}"; name: "airplane"; on: root.hs.air; onClicked: root.hs.toggleAir() }
                Tile { glyph: "\u{F0176}"; name: "caffeine"; on: root.hs.caffeine; onClicked: root.hs.toggleCaffeine() }
                Tile { glyph: on ? "\u{F036D}" : "\u{F036C}"; name: "mic"; on: root.hs.micMuted; onClicked: root.hs.toggleMic() }
                Tile { glyph: "\u{F044A}"; name: "record"; hasMenu: true; picked: root.pick === "rec"; onClicked: root.hs.record(); onMenu: root.toggle("rec") }
                Tile { glyph: "\u{F0483}"; name: "vpn"; on: root.hs.vpn; hasMenu: true; picked: root.pick === "vpn"
                    onClicked: { if (root.hs.vpnTap()) root.pick = "vpn"; } onMenu: root.toggle("vpn") }
                Tile { glyph: "\u{F050E}"; name: "dark"; on: !Glyph.light; onClicked: root.hs.toggleDark() }
            }

            // A
            Sheet {
                visible: root.pick === "vpn"
                Lb { x: 4; text: "vpn · " + root.hs.vpnList.length }
                Repeater {
                    model: root.hs.vpnList
                    Entry {
                        required property var modelData
                        width: parent.width
                        glyph: "\u{F0483}"
                        title: modelData.title !== undefined ? modelData.title : modelData.id
                        on: modelData.on
                        busy: root.hs.vpnBusy === modelData.id
                        sub: (modelData.on ? "connected" : busy ? "connecting" : "disconnected") + " · " + modelData.type
                        onTapped: modelData.on ? root.hs.vpnDown() : root.hs.vpnUp(modelData)
                        onForget: root.hs.vpnDelete(modelData)
                    }
                }
                Lb { visible: root.hs.vpnList.length === 0; x: 4; topPadding: 4; text: "no vpn profiles yet" }
                Entry { width: parent.width; glyph: "\u{F0415}"; title: "add vpn…"; sub: root.hs.vpnAddOpen ? "close" : "import .conf or .ovpn"; on: root.hs.vpnAddOpen
                    onTapped: { root.hs.vpnAddOpen = !root.hs.vpnAddOpen; root.hs.vpnMsg = ""; } }
                Rectangle {
                    visible: root.hs.vpnAddOpen
                    width: parent.width
                    height: 56
                    radius: 28
                    color: Glyph.s1
                    border { width: 1; color: Glyph.s3 }
                    onVisibleChanged: if (visible) { vp.text = ""; vp.forceActiveFocus(); } else root.forceActiveFocus()
                    TextInput {
                        id: vp
                        anchors { left: parent.left; leftMargin: 22; right: vgo.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        font { family: Glyph.mono; pixelSize: 14 }
                        color: Glyph.fg
                        selectionColor: Glyph.fg
                        selectedTextColor: Glyph.ink
                        clip: true
                        onAccepted: vgo.send()
                        Lb { visible: !vp.text; anchors.verticalCenter: parent.verticalCenter; text: "path · ~/wg0.conf"; color: Glyph.mute }
                    }
                    Rectangle {
                        id: vgo
                        function send() { if (vp.text) root.hs.importVpn(vp.text.trim()); }
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        width: 44; height: 44; radius: 22
                        color: vp.text ? Glyph.fg : Glyph.s3
                        Icon { anchors.centerIn: parent; text: "\u{F0054}"; color: vp.text ? Glyph.ink : Glyph.grey }
                        TapHandler { onTapped: vgo.send() }
                    }
                }
                Lb { visible: root.hs.vpnMsg !== ""; x: 4; text: root.hs.vpnMsg; color: Glyph.red; width: parent.width; elide: Text.ElideRight }
            }

            // A
            Sheet {
                visible: root.pick === "rec"
                Lb { x: 4; text: "recording · spectacle" }
                Choice { label: "area"; opts: ["screen", "region", "window"]; cur: Math.max(0, ["screen", "region", "window"].indexOf(root.hs.recArea)); onPicked: i => root.hs.recArea = ["screen", "region", "window"][i] }
                Rectangle {
                    width: parent.width
                    height: 54
                    radius: 27
                    color: Glyph.fg
                    Lb { anchors.centerIn: parent; text: "start recording"; color: Glyph.ink }
                    TapHandler { onTapped: root.hs.record() }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }

            // A
            Sheet {
                visible: root.pick === "night"
                Lb { x: 4; text: "night light · " + root.hs.ntemp + " k" }
                Choice {
                    label: "warmth"
                    opts: ["soft", "warm", "candle"]
                    cur: root.hs.ntemp >= 4600 ? 0 : (root.hs.ntemp >= 3600 ? 1 : 2)
                    onPicked: i => root.hs.setWarmth([5000, 4000, 3000][i])
                }
            }

            // D
            Slider { glyph: "\u{F00E0}"; visible: root.hs.bri >= 0; value: root.hs.bri; onMoved: v => root.hs.setBri(v) }
            Slider { glyph: root.hs.muted ? "\u{F075F}" : "\u{F057E}"; value: root.hs.muted ? 0 : root.hs.vol; onMoved: v => root.hs.setVol(v) }

            // P
            Row {
                visible: root.hs.profile !== ""
                width: parent.width
                spacing: 12
                Rectangle {
                    id: modes
                    readonly property var list: [{ id: "power-saver", label: "saver" }, { id: "balanced", label: "balanced" }, { id: "performance", label: "perf" }]
                    readonly property int at: Math.max(0, list.findIndex(m => m.id === root.hs.profile))
                    width: parent.width - 54 - 12
                    height: 54
                    radius: 27
                    color: Glyph.s2
                    readonly property real cell: (width - 12) / list.length
                    Rectangle {
                        x: 6 + modes.cell * modes.at
                        y: 6
                        width: modes.cell
                        height: parent.height - 12
                        radius: height / 2
                        color: Glyph.fg
                        Behavior on x { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
                    }
                    Repeater {
                        model: modes.list
                        Item {
                            id: mc
                            required property var modelData
                            required property int index
                            readonly property bool sel: modes.at === index
                            x: 6 + modes.cell * index
                            width: modes.cell
                            height: modes.height
                            Row {
                                anchors.centerIn: parent
                                spacing: 10
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3
                                    Repeater {
                                        model: 3
                                        Rectangle {
                                            required property int index
                                            anchors.bottom: parent.bottom
                                            width: 4
                                            height: 6 + index * 5
                                            radius: 2
                                            color: index <= mc.index ? (mc.sel ? Glyph.ink : Glyph.fg) : (mc.sel ? Glyph.mute : Glyph.s3)
                                        }
                                    }
                                }
                                Lb { anchors.verticalCenter: parent.verticalCenter; text: mc.modelData.label; color: mc.sel ? Glyph.ink : Glyph.grey }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.hs.setProfile(mc.modelData.id) }
                        }
                    }
                }
                Rectangle {
                    width: 54; height: 54; radius: 27
                    color: root.hs.game ? Glyph.fg : Glyph.s2
                    Behavior on color { ColorAnimation { duration: Glyph.t } }
                    Icon { anchors.centerIn: parent; text: "\u{F0297}"; font.pixelSize: 22; color: root.hs.game ? Glyph.ink : Glyph.fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.hs.toggleGame() }
                }
            }

            // M
            Rectangle {
                id: player
                readonly property var info: root.hs.player ? root.hs.player.info : ({ ok: false })
                visible: info.ok === true
                width: parent.width
                height: 86
                radius: 30
                color: Glyph.s2
                Rectangle {
                    id: art
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 62; height: 62; radius: 16
                    color: Glyph.s3
                    clip: true
                    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: player.info.art || ""; visible: status === Image.Ready; asynchronous: true }
                }
                Column {
                    anchors { left: art.right; leftMargin: 16; right: ctl.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; elide: Text.ElideRight; text: player.info.title || "Nothing on"; font { family: Glyph.ui; pixelSize: 16; weight: Font.DemiBold } color: Glyph.fg }
                    Text { width: parent.width; elide: Text.ElideRight; text: player.info.artist || ""; font { family: Glyph.ui; pixelSize: 13 } color: Glyph.grey }
                }
                Row {
                    id: ctl
                    anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    spacing: 20
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: "\u{F04AE}"; font.pixelSize: 20
                        TapHandler { onTapped: root.hs.mediaCtl("Previous") } }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44; height: 44; radius: 22; color: Glyph.red
                        Icon { anchors.centerIn: parent; color: "#FFFFFF"; font.pixelSize: 20; text: player.info.status === "Playing" ? "\u{F03E4}" : "\u{F040A}" }
                        TapHandler { onTapped: root.hs.mediaCtl("PlayPause") }
                    }
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: "\u{F04AD}"; font.pixelSize: 20
                        TapHandler { onTapped: root.hs.mediaCtl("Next") } }
                }
            }

            // N
            Item {
                visible: !!root.hs.notes
                width: parent.width
                height: 20
                Lb { x: 6; text: "notifications · " + nrep.count }
                Lb {
                    anchors.right: parent.right
                    rightPadding: 6
                    visible: nrep.count > 0
                    text: "clear all"
                    color: Glyph.fg
                    TapHandler { onTapped: root.hs.notes.clearAll() }
                }
            }
            Repeater {
                id: nrep
                model: root.hs.notes ? root.hs.notes.model : null
                delegate: Rectangle {
                    id: card
                    width: col.width
                    height: body.height + 32
                    radius: 26
                    color: Glyph.s2
                    border { width: model.urgency === 2 ? 1 : 0; color: Glyph.red }
                    Rectangle {
                        x: 18; y: 16; width: 42; height: 42; radius: 21; color: Glyph.s3
                        Icon { anchors.centerIn: parent; text: "\u{F009A}"; visible: !nicon.visible }
                        Kirigami.Icon { id: nicon; anchors.centerIn: parent; width: 24; height: 24; visible: valid; source: model.applicationIconName || "" }
                    }
                    Column {
                        id: body
                        x: 74; y: 16
                        width: parent.width - x - 18
                        Lb { width: parent.width; elide: Text.ElideRight; text: (model.applicationName || "app") + " · " + Qt.formatTime(model.created, "hh:mm"); px: 11 }
                        Text { width: parent.width; elide: Text.ElideRight; text: model.summary || ""; font { family: Glyph.ui; pixelSize: 15; weight: Font.DemiBold } color: Glyph.fg }
                        Text {
                            width: parent.width
                            visible: !!model.body
                            topPadding: 2
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: model.body || ""
                            font { family: Glyph.ui; pixelSize: 14 }
                            color: Glyph.grey
                        }
                    }
                    TapHandler { onTapped: root.hs.notes.remove(index) }
                }
            }
        }
        }
    }

    // I
    function bars(n) {
        const i = Math.min(3, Math.floor(n.signal / 100 * 4));
        return (n.secure ? ["\u{F0920}", "\u{F0923}", "\u{F0926}", "\u{F0929}"] : ["\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"])[i];
    }
    function btIcon(i) {
        return /audio|head/.test(i) ? "\u{F02CB}" : /mouse/.test(i) ? "\u{F037D}" : /keyboard/.test(i) ? "\u{F030C}" : /phone/.test(i) ? "\u{F03F2}" : "\u{F00AF}";
    }

    // P
    component Round: Rectangle {
        property string glyph
        property bool lit
        signal clicked
        width: 44; height: 44; radius: 22
        color: lit ? Glyph.fg : Glyph.s2
        Icon { anchors.centerIn: parent; text: parent.glyph; color: parent.lit ? Glyph.ink : Glyph.fg }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    component Sheet: Rectangle {
        default property alias content: sc.data
        width: col.width
        height: sc.height + 32
        radius: 30
        color: Glyph.s2
        Column { id: sc; x: 16; y: 16; width: parent.width - 32; spacing: 6 }
    }

    component Entry: Rectangle {
        id: en
        property string glyph
        property string title
        property string sub
        property bool on
        property bool busy
        signal tapped
        signal forget
        height: 56
        radius: 28
        color: hov.hovered ? Glyph.s3 : "transparent"
        Rectangle {
            id: ic
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 44; height: 44; radius: 22
            color: en.on ? Glyph.fg : Glyph.s3
            Icon {
                anchors.centerIn: parent
                text: en.glyph
                color: en.on ? Glyph.ink : Glyph.fg
                SequentialAnimation on opacity {
                    running: en.busy
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) parent.opacity = 1
                    NumberAnimation { to: 0.25; duration: 450 }
                    NumberAnimation { to: 1; duration: 450 }
                }
            }
        }
        Column {
            anchors { left: ic.right; leftMargin: 14; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            Text { width: parent.width; elide: Text.ElideRight; text: en.title; font { family: Glyph.ui; pixelSize: 15; weight: Font.DemiBold } color: Glyph.fg }
            Lb { px: 10; text: en.sub }
        }
        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: en.tapped() }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: en.forget() }
    }

    component Choice: Item {
        id: ch
        property string label
        property var opts: []
        property int cur
        signal picked(int i)
        width: parent.width
        height: 44
        Lb { x: 4; anchors.verticalCenter: parent.verticalCenter; text: ch.label; px: 10 }
        Rectangle {
            id: track
            x: 96
            width: parent.width - x
            height: parent.height
            radius: height / 2
            color: Glyph.s1
            readonly property real cell: (width - 8) / ch.opts.length
            Rectangle {
                x: 4 + track.cell * ch.cur
                y: 4
                width: track.cell
                height: parent.height - 8
                radius: height / 2
                color: Glyph.fg
                Behavior on x { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
            }
            Repeater {
                model: ch.opts
                Item {
                    id: cell
                    required property int index
                    required property var modelData
                    x: 4 + track.cell * index
                    width: track.cell
                    height: track.height
                    Lb { anchors.centerIn: parent; px: 10; text: cell.modelData; color: ch.cur === cell.index ? Glyph.ink : Glyph.grey }
                    TapHandler { onTapped: ch.picked(cell.index) }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
        }
    }

    component Pill: Rectangle {
        id: pill
        property bool on
        property bool picked
        property string glyph
        property string name
        property string sub
        signal clicked
        signal menu
        width: (col.width - 12) / 2
        height: 76
        radius: 38
        color: on ? Glyph.fg : Glyph.s2
        Behavior on color { ColorAnimation { duration: Glyph.t } }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => m.button === Qt.RightButton ? pill.menu() : pill.clicked()
        }
        Rectangle {
            id: pi
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 52; height: 52; radius: 26
            color: pill.on ? Glyph.ink : Glyph.s3
            Icon { anchors.centerIn: parent; text: pill.glyph; font.pixelSize: 22 }
        }
        Column {
            anchors { left: pi.right; leftMargin: 12; right: chev.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            Text { text: pill.name; font { family: Glyph.ui; pixelSize: 16; weight: Font.DemiBold } color: pill.on ? Glyph.ink : Glyph.fg }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: pill.sub
                font { family: Glyph.mono; pixelSize: 11; letterSpacing: 0.9; capitalization: Font.AllUppercase }
                color: pill.on ? Glyph.ink : Glyph.fg
                opacity: 0.6
            }
        }
        Icon {
            id: chev
            anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
            text: "\u{F0140}"
            font.pixelSize: 18
            color: pill.on ? Glyph.ink : Glyph.fg
            opacity: pill.picked ? 1 : 0.4
            rotation: pill.picked ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
            MouseArea { anchors.fill: parent; anchors.margins: -12; cursorShape: Qt.PointingHandCursor; onClicked: pill.menu() }
        }
    }

    component Tile: Column {
        id: tile
        property bool on
        property bool hasMenu
        property bool picked
        property string glyph
        property string name
        signal clicked
        signal menu
        width: col.width / 4
        spacing: 8
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 68; height: 68; radius: 34
            color: tile.on ? Glyph.fg : Glyph.s2
            Behavior on color { ColorAnimation { duration: Glyph.t } }
            Icon { anchors.centerIn: parent; text: tile.glyph; font.pixelSize: 24; color: tile.on ? Glyph.ink : Glyph.fg }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: m => (m.button === Qt.RightButton && tile.hasMenu) ? tile.menu() : tile.clicked()
            }
        }
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: lrow.width
            height: lrow.height
            Row {
                id: lrow
                spacing: 3
                Lb { anchors.verticalCenter: parent.verticalCenter; text: tile.name; px: 10; color: tile.picked || tile.on ? Glyph.fg : Glyph.grey }
                Icon {
                    visible: tile.hasMenu
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u{F0140}"
                    font.pixelSize: 13
                    color: tile.picked ? Glyph.fg : Glyph.grey
                    rotation: tile.picked ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: Glyph.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Glyph.glide } }
                }
            }
            MouseArea { anchors.fill: parent; anchors.margins: -6; enabled: tile.hasMenu; cursorShape: Qt.PointingHandCursor; onClicked: tile.menu() }
        }
    }

    component Slider: Rectangle {
        id: sl
        property real value
        property string glyph
        signal moved(real v)
        readonly property real shown: area.pressed ? area.v : value
        width: col.width
        height: 54
        radius: 27
        color: Glyph.s2
        Row {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 11 - 2.8
            Repeater {
                model: Math.max(0, Math.floor((sl.width - 20) / 11) + 1)
                Rectangle { width: 2.8; height: 2.8; radius: 1.4; color: Glyph.mute }
            }
        }
        Rectangle {
            width: Math.max(height, sl.width * sl.shown)
            height: parent.height
            radius: 27
            color: Glyph.fg
            Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; text: sl.glyph; font.pixelSize: 21; color: Glyph.ink }
        }
        Rectangle {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: val.width + 16
            height: val.height + 8
            radius: 10
            color: Glyph.s2
            Lb { id: val; anchors.centerIn: parent; text: Math.round(sl.shown * 100) }
        }
        MouseArea {
            id: area
            property real v
            anchors.fill: parent
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            function set(x) { v = Math.max(0, Math.min(1, x / width)); sl.moved(v); }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x); }
        }
    }
}
