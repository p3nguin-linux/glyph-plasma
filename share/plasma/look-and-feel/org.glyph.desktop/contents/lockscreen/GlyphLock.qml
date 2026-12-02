import QtQuick

// P
Rectangle {
    id: root
    color: "#000000"

    readonly property color s1: "#0E0E0E"
    readonly property color s3: "#2A2A2A"
    readonly property color grey: "#8C8C8C"
    readonly property color fg: "#F2F2F2"
    readonly property color red: "#D71921"

    LoginConfig { id: cfg }

    readonly property string fullName: (typeof kscreenlocker_userName !== "undefined" && kscreenlocker_userName) ? kscreenlocker_userName : ""
    property bool fail: false
    property bool busy: false
    property bool wantRespond: false
    property bool leaving: false
    property bool blink: true
    property var now: new Date()

    function two(n) { return n < 10 ? "0" + n : "" + n; }

    Component.onCompleted: {
        console.log("glyph-lock: pantalla de bloqueo Glyph cargada");
        t = 1;
        pwd.forceActiveFocus();
        try { authenticator.startAuthenticating(); } catch (e2) { }
    }

    function submit() {
        if (leaving) return;
        if (authenticator.unlocked) { leaving = true; Qt.quit(); return; }
        if (busy || pwd.text.length === 0) return;
        busy = true;
        if (authenticator.promptForSecret) {
            authenticator.respond(pwd.text);
        } else {
            wantRespond = true;
            authenticator.startAuthenticating();
        }
    }

    Connections {
        target: authenticator
        function onPromptForSecretChanged() {
            if (authenticator.promptForSecret && root.wantRespond) {
                root.wantRespond = false;
                authenticator.respond(pwd.text);
            }
        }
        function onSucceeded() { root.busy = false; root.leaving = true; quitTimer.start(); }
        function onFailed() {
            if (!root.busy) return;
            root.busy = false;
            root.wantRespond = false;
            root.fail = true;
            pwd.text = "";
            shake.restart();
            authenticator.startAuthenticating();
        }
    }
    Timer { id: quitTimer; interval: 300; onTriggered: Qt.quit() }
    Timer { running: true; interval: 500; repeat: true; onTriggered: root.blink = !root.blink }
    Timer { running: true; interval: 1000; repeat: true; onTriggered: root.now = new Date() }

    property real t: 0
    Behavior on t { NumberAnimation { duration: root.leaving ? 300 : 1100 } }
    onLeavingChanged: if (leaving) t = 0
    function ph(a, b) { var x = Math.max(0, Math.min(1, (t - a) / (b - a))); return 1 - Math.pow(1 - x, 4); }
    property real wave: 0
    NumberAnimation on wave { running: root.busy; from: 0; to: 1; duration: 700; loops: Animation.Infinite }

    focus: true
    Keys.onPressed: function (event) {
        if (event.text && event.text.length > 0 && event.key !== Qt.Key_Escape) { pwd.forceActiveFocus(); }
    }
    MouseArea { anchors.fill: parent; onClicked: pwd.forceActiveFocus() }

    Item {
        id: stage
        property real s: Math.max(0.1, Math.min(root.width / 1920, root.height / 1080))
        width: root.width / s
        height: root.height / s
        scale: s
        transformOrigin: Item.TopLeft

        Item {
            anchors.fill: parent
            opacity: root.ph(0, 0.6)
            DotWall {
                anchors.fill: parent
                visible: cfg.image
                source: cfg.image ? Qt.resolvedUrl("login-bg") : ""
                dots: cfg.dots
            }
            Canvas {
                visible: cfg.grid && !cfg.image
                anchors.fill: parent
                onPaint: {
                    var c = getContext("2d");
                    c.clearRect(0, 0, width, height);
                    c.fillStyle = "#1A1A1A";
                    for (var y = 16; y < height; y += 32)
                        for (var x = 16; x < width; x += 32) { c.beginPath(); c.arc(x, y, 1.5, 0, 6.2832); c.fill(); }
                }
            }
            Canvas {
                id: orb
                visible: cfg.orb && !cfg.image
                x: stage.width - 720
                y: stage.height - 580
                width: 1100
                height: 1100
                property real phase: 0
                opacity: Math.round((0.30 + 0.06 * Math.sin(phase * 2 * Math.PI / 8)) * 255) / 255
                Timer { running: orb.visible; interval: 100; repeat: true; onTriggered: orb.phase = (orb.phase + 0.1) % 8 }
                onPaint: {
                    var c = getContext("2d");
                    c.clearRect(0, 0, width, height);
                    c.fillStyle = "#F2F2F2";
                    var step = 14;
                    for (var y = step / 2; y < 1100; y += step) {
                        for (var x = step / 2; x < 1100; x += step) {
                            var dc = Math.sqrt((x - 550) * (x - 550) + (y - 550) * (y - 550));
                            if (dc > 550) continue;
                            var i = 1 - Math.sqrt((x - 352) * (x - 352) + (y - 330) * (y - 330)) / 730;
                            if (i <= 0.04) continue;
                            c.beginPath();
                            c.arc(x, y, (step / 2) * Math.sqrt(i), 0, 6.2832);
                            c.fill();
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 150
            text: Qt.formatDate(root.now, "dddd · d MMMM")
            font.family: "Space Mono"
            font.pixelSize: 14
            font.letterSpacing: 2
            font.capitalization: Font.AllUppercase
            color: root.grey
            opacity: root.ph(0.15, 0.55)
            transform: Translate { y: 16 * (1 - root.ph(0.15, 0.55)) }
        }
        DotNum {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 220
            cell: 46
            text: two(root.now.getHours()) + ":" + two(root.now.getMinutes())
            colonOpacity: root.blink ? 1 : 0.2
            color: root.fg
            opacity: root.ph(0, 0.5)
            transform: Translate { y: -40 * (1 - root.ph(0, 0.5)) }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 120
            spacing: 16

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96
                height: 96
                opacity: root.ph(0.3, 0.7)
                transform: Translate { y: 24 * (1 - root.ph(0.3, 0.7)) }
                Repeater {
                    model: 32
                    Rectangle {
                        property real a: index / 32 * 2 * Math.PI - Math.PI / 2
                        x: 48 * (1 + Math.cos(a)) - 3
                        y: 48 * (1 + Math.sin(a)) - 3
                        width: 6
                        height: 6
                        radius: 3
                        color: root.t > 0.35 ? root.fg : root.s3
                        Behavior on color { SequentialAnimation { PauseAnimation { duration: index * 8 } ColorAnimation { duration: 120 } } }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: (root.fullName || "?").charAt(0).toUpperCase()
                    font.family: "Space Grotesk"
                    font.pixelSize: 38
                    color: root.fg
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.fullName
                font.family: "Space Grotesk"
                font.pixelSize: 22
                color: root.fg
                opacity: root.ph(0.4, 0.75)
                transform: Translate { y: 16 * (1 - root.ph(0.4, 0.75)) }
            }

            Rectangle {
                id: field
                anchors.horizontalCenter: parent.horizontalCenter
                width: 58 + (380 - 58) * root.ph(0.5, 0.9)
                height: 58
                radius: 29
                opacity: root.ph(0.45, 0.6)
                color: root.s1
                border.width: 1
                border.color: root.fail ? root.red : root.s3

                TextInput {
                    id: pwd
                    width: 1
                    height: 1
                    opacity: 0
                    echoMode: TextInput.Password
                    focus: true
                    enabled: !root.leaving
                    onTextChanged: if (text.length) root.fail = false
                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.submit(); event.accepted = true; }
                        else if (event.key === Qt.Key_Escape) { text = ""; event.accepted = true; }
                    }
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 14
                    opacity: root.ph(0.75, 1)
                    Repeater {
                        id: typed
                        model: Math.min(pwd.text.length, 16)
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 11
                            height: 11
                            radius: 5.5
                            color: root.fail ? root.red : root.fg
                            opacity: root.busy && Math.abs(root.wave * (typed.count + 2) - 1 - index) > 1.2 ? 0.3 : 1
                            NumberAnimation on scale { from: 0.2; to: 1; duration: 180; easing.type: Easing.OutCubic }
                        }
                    }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 2; height: 24; color: root.red; opacity: root.blink ? 1 : 0 }
                    Repeater {
                        model: Math.max(0, 6 - pwd.text.length)
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 11; height: 11; radius: 5.5; color: root.s3 }
                    }
                }
                SequentialAnimation {
                    id: shake
                    loops: 2
                    NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -10; duration: 50 }
                    NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 10; duration: 80 }
                    NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: root.ph(0.8, 1)
                text: root.busy ? "checking…" : root.fail ? "wrong password · try again" : "locked · enter password"
                font.family: "Space Mono"
                font.pixelSize: 12
                font.letterSpacing: 1.7
                font.capitalization: Font.AllUppercase
                color: root.fail ? root.red : root.grey
            }
        }
    }
}
