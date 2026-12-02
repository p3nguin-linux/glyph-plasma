import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.plasma.plasma5support as P5Support

// L
Window {
    id: win
    visible: true
    title: "Login Configurate"
    width: 940
    height: 680
    minimumWidth: 880
    minimumHeight: 640
    color: "#000000"

    // P
    readonly property color cBg: "#000000"
    readonly property color cS1: "#0E0E0E"
    readonly property color cS2: "#1A1A1A"
    readonly property color cS3: "#2A2A2A"
    readonly property color cMute: "#4A4A4A"
    readonly property color cGrey: "#8C8C8C"
    readonly property color cFg: "#F2F2F2"
    readonly property color cRed: "#D71921"
    readonly property string ui: "Space Grotesk"
    readonly property string mono: "Space Mono"

    // E
    property string styleId: "1"
    property bool dots: true
    property bool grid: true
    property bool orb: true
    property string img: ""
    property var applied: ({ styleId: "1", dots: true, grid: true, orb: true, img: "" })
    readonly property bool hasImg: img !== ""
    readonly property bool dirty: styleId !== applied.styleId || dots !== applied.dots || grid !== applied.grid
                                  || orb !== applied.orb || img !== applied.img
    property bool busy: false
    property bool diagOpen: false
    property string diagText: ""

    function snapshot() { return { styleId: styleId, dots: dots, grid: grid, orb: orb, img: img }; }
    function sq(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function fileUrl(p) { return p === "" ? "" : "file://" + p.split("/").map(encodeURIComponent).join("/"); }
    function baseName(p) { return p.split("/").pop(); }
    readonly property string bin: "\"$HOME/.local/bin/login-configurate-apply\""

    // E
    P5Support.DataSource {
        id: ds
        engine: "executable"
        connectedSources: []
        property var cbs: ({})
        property int seq: 0
        onNewData: (source, data) => {
            const cb = cbs[source];
            delete cbs[source];
            disconnectSource(source);
            if (cb) cb(Number(data["exit code"] ?? 0), (data["stdout"] ?? "").toString(), (data["stderr"] ?? "").toString());
        }
        function run(cmd, cb) {
            const key = cmd + "  # " + (++seq);
            cbs[key] = cb;
            connectSource(key);
        }
    }

    function toast(msg, bad) {
        toastText.text = msg;
        toastBox.bad = bad;
        toastBox.shown = true;
        toastTimer.restart();
    }

    function load() {
        ds.run(bin + " --show", (code, out) => {
            const s = { styleId: "1", dots: true, grid: true, orb: true, img: "" };
            out.split("\n").forEach(line => {
                const i = line.indexOf("=");
                if (i < 1) return;
                const k = line.slice(0, i), v = line.slice(i + 1);
                if (k === "STYLE") s.styleId = v === "2" ? "2" : "1";
                else if (k === "DOTS") s.dots = v === "1";
                else if (k === "GRID") s.grid = v === "1";
                else if (k === "ORB") s.orb = v === "1";
                else if (k === "IMG") s.img = v;
            });
            styleId = s.styleId; dots = s.dots; grid = s.grid; orb = s.orb; img = s.img;
            applied = s;
        });
    }

    function applyNow() {
        if (busy || !dirty) return;
        busy = true;
        const cmd = bin + " --apply " + styleId + " " + (dots ? 1 : 0) + " " + (grid ? 1 : 0) + " " + (orb ? 1 : 0) + " " + sq(img);
        ds.run(cmd, (code, out, err) => {
            busy = false;
            if (code === 0) { applied = snapshot(); toast("Listo: inicio de sesión y pantalla de bloqueo actualizados", false); }
            else if (code === 3) toast("El bloqueo se actualizó, pero el inicio de sesión no (¿cancelaste la contraseña?). Pulsa Aplicar para reintentar.", true);
            else toast((out.trim() || err.trim() || "No se pudo aplicar"), true);
        });
    }

    function testLock() {
        if (dirty) { toast("Primero pulsa «Aplicar cambios»: la prueba usa lo que ya está aplicado.", true); return; }
        ds.run(bin + " --test", (code, out) => { if (code !== 0) toast(out.trim() || "No se pudo abrir la prueba", true); });
    }

    function showDiag() {
        diagText = "Ejecutando el diagnóstico (unos 6 segundos)…";
        diagOpen = true;
        ds.run(bin + " --diag", (code, out, err) => { diagText = (out + err).trim() || "Sin datos."; });
    }

    Component.onCompleted: load()

    Shortcut { sequences: ["Ctrl+Q"]; onActivated: Qt.quit() }
    Shortcut { sequences: ["Esc"]; enabled: win.diagOpen; onActivated: win.diagOpen = false }

    FileDialog {
        id: fd
        title: "Elegir imagen de fondo"
        nameFilters: ["Imágenes (*.png *.jpg *.jpeg *.webp *.gif *.bmp)", "Todos los archivos (*)"]
        onAccepted: win.img = decodeURIComponent(String(selectedFile).replace(/^file:\/\//, ""))
    }

    // C
    component GButton: Rectangle {
        id: btn
        property string text: ""
        property bool primary: false
        signal clicked()
        implicitWidth: label.implicitWidth + 40
        implicitHeight: 40
        radius: 20
        opacity: enabled ? 1 : 0.4
        color: primary ? (ma.containsMouse ? "#FFFFFF" : "#F2F2F2") : (ma.containsMouse ? "#2A2A2A" : "#1A1A1A")
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            id: label
            anchors.centerIn: parent
            text: btn.text
            font.family: "Space Grotesk"
            font.pixelSize: 14
            font.weight: Font.Medium
            color: btn.primary ? "#000000" : "#F2F2F2"
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
    }

    component GSwitch: Rectangle {
        id: sw
        property bool checked: false
        signal toggled(bool value)
        width: 44
        height: 24
        radius: 12
        color: checked ? "#F2F2F2" : "#2A2A2A"
        opacity: enabled ? 1 : 0.4
        Behavior on color { ColorAnimation { duration: 140 } }
        Rectangle {
            width: 18; height: 18; radius: 9
            y: 3
            x: sw.checked ? parent.width - width - 3 : 3
            color: sw.checked ? "#000000" : "#8C8C8C"
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled(!sw.checked) }
    }

    component Art: Rectangle {
        id: art
        property string styleId: "1"
        property bool hasImage: false
        property string imageSource: ""
        property bool dots: true
        property bool grid: true
        property bool orb: true
        property bool mini: false
        color: "#000000"
        radius: 8
        clip: true
        border { width: 1; color: "#2A2A2A" }

        Image {
            anchors.fill: parent
            visible: art.hasImage
            source: art.hasImage ? art.imageSource : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 900
            opacity: art.dots ? 0.85 : 1
        }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.3; visible: art.hasImage }

        Canvas {
            id: cv
            anchors.fill: parent
            property var sig: [art.styleId, art.hasImage, art.dots, art.grid, art.orb, art.mini]
            onSigChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                const w = width, h = height;
                ctx.clearRect(0, 0, w, h);
                if (w < 4 || h < 4) return;
                if (art.hasImage) {
                    if (art.dots) {
                        const p = art.mini ? 4 : 6;
                        ctx.fillStyle = "rgba(0,0,0,0.6)";
                        for (let y = p / 2; y < h; y += p) for (let x = p / 2; x < w; x += p) {
                            ctx.beginPath(); ctx.arc(x, y, p * 0.34, 0, Math.PI * 2); ctx.fill();
                        }
                    }
                } else {
                    if (art.grid) {
                        const p = art.mini ? 8 : 16;
                        ctx.fillStyle = "#3A3A3A";
                        for (let y = p / 2; y < h; y += p) for (let x = p / 2; x < w; x += p) {
                            ctx.beginPath(); ctx.arc(x, y, art.mini ? 0.7 : 1.1, 0, Math.PI * 2); ctx.fill();
                        }
                    }
                    if (art.orb) {
                        const cx = w * 0.8, cy = h * 0.66, R = Math.min(w, h) * 0.34, p = art.mini ? 4 : 7;
                        ctx.fillStyle = "#D8D8D8";
                        for (let y = cy - R; y <= cy + R; y += p) for (let x = cx - R; x <= cx + R; x += p) {
                            const d = Math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / R;
                            if (d > 1) continue;
                            ctx.beginPath(); ctx.arc(x, y, Math.max(0.3, (p / 2) * (1 - d * 0.85)), 0, Math.PI * 2); ctx.fill();
                        }
                    }
                }
                if (art.styleId === "2") {
                    const cx = w / 2, cy = h * 0.46, R = Math.min(w, h) * 0.3;
                    ctx.lineWidth = art.mini ? 1 : 2;
                    for (let i = 0; i < 60; i++) {
                        const a = i / 60 * Math.PI * 2 - Math.PI / 2, major = i % 5 === 0;
                        const r1 = R * (major ? 0.86 : 0.93);
                        ctx.strokeStyle = i === 40 ? "#D71921" : (i < 40 ? "#F2F2F2" : "#4A4A4A");
                        ctx.beginPath();
                        ctx.moveTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
                        ctx.lineTo(cx + Math.cos(a) * R, cy + Math.sin(a) * R);
                        ctx.stroke();
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: art.styleId === "2" ? art.height * 0.46 - height / 2 : art.height * 0.16
            text: "12:34"
            font.family: "Doto"
            font.weight: Font.Bold
            font.pixelSize: art.styleId === "2" ? Math.round(art.height * (art.mini ? 0.17 : 0.16)) : Math.round(art.height * (art.mini ? 0.26 : 0.24))
            color: "#F2F2F2"
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: art.styleId === "2" ? art.height * 0.84 : art.height * 0.6
            width: art.width * 0.42
            height: art.mini ? 9 : 26
            radius: height / 2
            color: "#1A1A1A"
            border { width: 1; color: "#2A2A2A" }
            Row {
                anchors.centerIn: parent
                spacing: art.mini ? 3 : 6
                Repeater {
                    model: 5
                    Rectangle { width: art.mini ? 2 : 4; height: width; radius: width / 2; color: "#8C8C8C" }
                }
            }
        }
    }

    // P
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 28
        spacing: 18

        ColumnLayout {
            spacing: 4
            Text {
                text: "Login Configurate"
                font.family: win.ui; font.pixelSize: 28; font.weight: Font.DemiBold
                color: win.cFg
            }
            Text {
                text: "Elige cómo se ven el inicio de sesión y la pantalla de bloqueo. Cambia lo que quieras y pulsa Aplicar al final."
                font.family: win.ui; font.pixelSize: 14
                color: win.cGrey
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 32

            // I
            ColumnLayout {
                Layout.preferredWidth: 400
                Layout.maximumWidth: 400
                Layout.alignment: Qt.AlignTop
                spacing: 12

                Art {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 250
                    radius: 12
                    styleId: win.styleId
                    hasImage: win.hasImg
                    imageSource: win.fileUrl(win.img)
                    dots: win.dots
                    grid: win.grid
                    orb: win.orb
                }
                Text {
                    text: "Vista previa aproximada"
                    font.family: win.ui; font.pixelSize: 12
                    color: win.cGrey
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: tip.implicitHeight + 24
                    radius: 12
                    color: win.cS1
                    Text {
                        id: tip
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
                        wrapMode: Text.WordWrap
                        text: "Al aplicar, Plasma te pedirá tu contraseña una sola vez. Es normal: hace falta para cambiar la pantalla de inicio de sesión del sistema."
                        font.family: win.ui; font.pixelSize: 12
                        color: win.cGrey
                    }
                }
            }

            // D
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 20

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: "1  ·  ESTILO"; font.family: win.ui; font.pixelSize: 11; font.letterSpacing: 1.6; color: win.cGrey }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        Repeater {
                            model: [
                                { id: "1", name: "Clásico", desc: "Reloj de puntos y campo de contraseña" },
                                { id: "2", name: "Nuevo", desc: "Disco con tacómetro de glifos" }
                            ]
                            delegate: Rectangle {
                                id: card
                                required property var modelData
                                readonly property bool sel: win.styleId === modelData.id
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: 92
                                radius: 14
                                color: cma.containsMouse ? win.cS2 : win.cS1
                                border { width: sel ? 2 : 1; color: sel ? win.cFg : win.cS3 }
                                Behavior on color { ColorAnimation { duration: 120 } }
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12
                                    Art {
                                        Layout.preferredWidth: 96
                                        Layout.preferredHeight: 66
                                        mini: true
                                        styleId: card.modelData.id
                                        grid: true
                                        orb: false
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        RowLayout {
                                            spacing: 6
                                            Text { text: card.modelData.name; font.family: win.ui; font.pixelSize: 15; font.weight: Font.DemiBold; color: win.cFg }
                                            Rectangle { visible: card.sel; width: 7; height: 7; radius: 3.5; color: win.cRed }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: card.modelData.desc
                                            wrapMode: Text.WordWrap
                                            font.family: win.ui; font.pixelSize: 12
                                            color: win.cGrey
                                        }
                                    }
                                }
                                MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.styleId = card.modelData.id }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: "2  ·  FONDO"; font.family: win.ui; font.pixelSize: 11; font.letterSpacing: 1.6; color: win.cGrey }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 76
                        radius: 14
                        color: win.cS1
                        border { width: 1; color: win.cS3 }
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 12
                            Rectangle {
                                Layout.preferredWidth: 84
                                Layout.preferredHeight: 52
                                radius: 8
                                color: win.cS2
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    visible: win.hasImg
                                    source: win.fileUrl(win.img)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize.width: 200
                                }
                                Text { visible: !win.hasImg; anchors.centerIn: parent; text: "∷"; font.pixelSize: 26; color: win.cMute }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: win.hasImg ? win.baseName(win.img) : "Sin imagen"
                                    elide: Text.ElideMiddle
                                    font.family: win.ui; font.pixelSize: 14; font.weight: Font.Medium
                                    color: win.cFg
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: win.hasImg ? "Tu imagen se usa de fondo" : "Se usa la rejilla y la esfera de puntos"
                                    elide: Text.ElideRight
                                    font.family: win.ui; font.pixelSize: 12
                                    color: win.cGrey
                                }
                            }
                            GButton { text: "Elegir imagen…"; onClicked: fd.open() }
                            GButton { text: "Quitar"; visible: win.hasImg; onClicked: win.img = "" }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: "3  ·  DETALLES"; font.family: win.ui; font.pixelSize: 11; font.letterSpacing: 1.6; color: win.cGrey }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: rows.implicitHeight + 8
                        radius: 14
                        color: win.cS1
                        border { width: 1; color: win.cS3 }
                        ColumnLayout {
                            id: rows
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 0
                            Repeater {
                                model: [
                                    { key: "dots", title: "Imagen como puntos", hint: "Dibuja tu imagen como una matriz de puntos, estilo Glyph", needsImage: true },
                                    { key: "grid", title: "Rejilla de puntos", hint: "Puntos de fondo cuando no hay imagen", needsImage: false },
                                    { key: "orb", title: "Esfera de semitono", hint: "Una esfera de puntos cuando no hay imagen", needsImage: false }
                                ]
                                delegate: Item {
                                    id: row
                                    required property var modelData
                                    required property int index
                                    readonly property bool usable: modelData.needsImage ? win.hasImg : !win.hasImg
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 58
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        spacing: 12
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            opacity: row.usable ? 1 : 0.45
                                            Text { text: row.modelData.title; font.family: win.ui; font.pixelSize: 14; font.weight: Font.Medium; color: win.cFg }
                                            Text {
                                                Layout.fillWidth: true
                                                text: row.usable ? row.modelData.hint : (row.modelData.needsImage ? "Elige una imagen para usarlo" : "No se usa mientras haya una imagen")
                                                elide: Text.ElideRight
                                                font.family: win.ui; font.pixelSize: 12; color: win.cGrey
                                            }
                                        }
                                        GSwitch {
                                            enabled: row.usable
                                            checked: row.modelData.key === "dots" ? win.dots : row.modelData.key === "grid" ? win.grid : win.orb
                                            onToggled: value => {
                                                if (row.modelData.key === "dots") win.dots = value;
                                                else if (row.modelData.key === "grid") win.grid = value;
                                                else win.orb = value;
                                            }
                                        }
                                    }
                                    Rectangle { visible: row.index < 2; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 16; rightMargin: 16 } height: 1; color: win.cS2 }
                                }
                            }
                        }
                    }
                }
            }
        }

        // P
        Rectangle { Layout.fillWidth: true; height: 1; color: win.cS2 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            GButton { text: "Probar bloqueo"; onClicked: win.testLock() }
            GButton { text: "Diagnóstico"; onClicked: win.showDiag() }
            Item { Layout.fillWidth: true }
            Row {
                spacing: 8
                Layout.alignment: Qt.AlignVCenter
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8; height: 8; radius: 4
                    color: win.busy ? win.cFg : win.dirty ? win.cRed : win.cMute
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.busy ? "Aplicando… escribe tu contraseña si te la piden" : win.dirty ? "Cambios sin aplicar" : "Todo aplicado"
                    font.family: win.ui; font.pixelSize: 13
                    color: win.dirty || win.busy ? win.cFg : win.cGrey
                }
            }
            GButton { text: win.busy ? "Aplicando…" : "Aplicar cambios"; primary: true; enabled: win.dirty && !win.busy; onClicked: win.applyNow() }
        }
    }

    // D
    Rectangle {
        anchors.fill: parent
        visible: win.diagOpen
        color: "#E6000000"
        MouseArea { anchors.fill: parent; hoverEnabled: true }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 760)
            height: Math.min(parent.height - 80, 520)
            radius: 16
            color: win.cS1
            border { width: 1; color: win.cS3 }
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "Diagnóstico del bloqueo"; font.family: win.ui; font.pixelSize: 18; font.weight: Font.DemiBold; color: win.cFg }
                    GButton { text: "Cerrar"; onClicked: win.diagOpen = false }
                }
                Flickable {
                    id: fl
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: dt.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    Text {
                        id: dt
                        width: fl.width
                        text: win.diagText
                        wrapMode: Text.WrapAnywhere
                        font.family: win.mono; font.pixelSize: 12
                        color: win.cFg
                    }
                }
            }
        }
    }

    // A
    Rectangle {
        id: toastBox
        property bool shown: false
        property bool bad: false
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 84 }
        width: Math.min(parent.width - 60, toastText.implicitWidth + 40)
        height: toastText.implicitHeight + 24
        radius: 14
        color: bad ? "#3A0B0E" : "#1A1A1A"
        border { width: 1; color: bad ? win.cRed : win.cS3 }
        opacity: shown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Text {
            id: toastText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, toastBox.parent.width - 100)
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            font.family: win.ui; font.pixelSize: 13
            color: win.cFg
        }
        Timer { id: toastTimer; interval: 4500; onTriggered: toastBox.shown = false }
    }
}
