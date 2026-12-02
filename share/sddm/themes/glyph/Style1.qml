import QtQuick 2.15

// S
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#000000"

    readonly property color s1: "#0E0E0E"
    readonly property color s2: "#1A1A1A"
    readonly property color s3: "#2A2A2A"
    readonly property color grey: "#8C8C8C"
    readonly property color fg: "#F2F2F2"
    readonly property color red: "#D71921"

    readonly property bool clock24: config.clock24 !== "false"
    readonly property bool hasImg: String(config.background || "") !== ""
    readonly property bool dotsOn: String(config.dots) !== "false"
    readonly property bool showOrb: String(config.showOrb) !== "false" && !hasImg
    readonly property bool showGrid: String(config.showGrid) !== "false" && !hasImg

    FontLoader { id: fUi; source: "fonts/SpaceGrotesk-Regular.otf" }
    FontLoader { id: fMono; source: "fonts/SpaceMono-Regular.ttf" }

    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool fail: false
    property bool busy: false
    property bool leaving: false
    property bool blink: true
    property var now: new Date()

    ListView {
        id: uv
        width: 10; height: 10; opacity: 0; interactive: false; cacheBuffer: 100000
        orientation: ListView.Horizontal
        model: userModel
        currentIndex: root.userIndex
        delegate: Item { width: 1; height: 10; property string uName: name; property string uReal: realName }
    }
    ListView {
        id: sv
        width: 10; height: 10; opacity: 0; interactive: false; cacheBuffer: 100000
        orientation: ListView.Horizontal
        model: sessionModel
        currentIndex: root.sessionIndex
        delegate: Item { width: 1; height: 10; property string sName: name }
    }
    function userName() { return uv.currentItem ? uv.currentItem.uName : ""; }
    function userReal() { return uv.currentItem ? (uv.currentItem.uReal || uv.currentItem.uName) : ""; }
    function sessionName() { return sv.currentItem ? sv.currentItem.sName : ""; }

    function two(n) { return n < 10 ? "0" + n : "" + n; }
    function hh() { var h = now.getHours(); return clock24 ? two(h) : "" + (h % 12 || 12); }
    function submit() {
        if (busy || leaving || pwd.text.length === 0) return;
        busy = true;
        sddm.login(userName(), pwd.text, sessionIndex);
    }

    Timer { running: true; interval: 500; repeat: true; onTriggered: root.blink = !root.blink }
    Timer { running: true; interval: 1000; repeat: true; onTriggered: root.now = new Date() }

    Connections {
        target: sddm
        onLoginSucceeded: { root.busy = false; root.leaving = true; }
        onLoginFailed: { root.busy = false; root.fail = true; pwd.text = ""; shake.restart(); pwd.forceActiveFocus(); }
    }

    property real t: 0
    Behavior on t { NumberAnimation { duration: root.leaving ? 450 : 1100 } }
    Component.onCompleted: { t = 1; pwd.forceActiveFocus(); }
    onLeavingChanged: t = leaving ? 0 : 1
    function ph(a, b) { var x = Math.max(0, Math.min(1, (t - a) / (b - a))); return 1 - Math.pow(1 - x, 4); }
    property real wave: 0
    NumberAnimation on wave { running: root.busy; from: 0; to: 1; duration: 700; loops: Animation.Infinite }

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
                visible: root.hasImg
                source: root.hasImg ? Qt.resolvedUrl(String(config.background)) : ""
                dots: root.dotsOn
            }
            Canvas {
                visible: root.showGrid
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
                visible: root.showOrb
                x: stage.width - 720
                y: stage.height - 580
                width: 1100
                height: 1100
                property real phase: 0
                opacity: 0.18 + 0.06 * Math.sin(phase * 2 * Math.PI / 8) + 0.12
                NumberAnimation on phase { from: 0; to: 8; duration: 8000; loops: Animation.Infinite }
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
            font.family: fMono.name
            font.pixelSize: 14
            font.letterSpacing: 2
            font.capitalization: Font.AllUppercase
            color: root.grey
            opacity: root.ph(0.15, 0.55)
            transform: Translate { y: 16 * (1 - root.ph(0.15, 0.55)) }
        }
        DotNum {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: 220
            cell: 46
            text: root.hh() + ":" + root.two(root.now.getMinutes())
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

            Row {
                id: urow
                anchors.horizontalCenter: parent.horizontalCenter
                height: 96
                spacing: 24
                opacity: root.ph(0.3, 0.7)
                transform: Translate { y: 24 * (1 - root.ph(0.3, 0.7)) }
                Repeater {
                    model: userModel
                    delegate: Item {
                        id: ud
                        readonly property bool sel: index === root.userIndex
                        readonly property real sz: sel ? 96 : 60
                        readonly property string nm: (model.realName && model.realName.length > 0) ? model.realName : model.name
                        width: sz
                        height: sz
                        anchors.verticalCenter: parent.verticalCenter
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Repeater {
                            model: 32
                            Rectangle {
                                property real a: index / 32 * 2 * Math.PI - Math.PI / 2
                                width: ud.sel ? 6 : 4
                                height: width
                                radius: width / 2
                                x: ud.sz / 2 * (1 + Math.cos(a)) - width / 2
                                y: ud.sz / 2 * (1 + Math.sin(a)) - height / 2
                                color: root.t > 0.35 ? (ud.sel ? root.fg : root.s3) : root.s3
                                Behavior on color { SequentialAnimation { PauseAnimation { duration: index * 8 } ColorAnimation { duration: 120 } } }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: ud.nm.charAt(0).toUpperCase()
                            font.family: fUi.name
                            font.pixelSize: ud.sz * 0.4
                            color: ud.sel ? root.fg : root.s3
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.userIndex = index; pwd.text = ""; root.fail = false; pwd.forceActiveFocus(); }
                        }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.userReal()
                font.family: fUi.name
                font.pixelSize: 22
                color: root.fg
                opacity: root.ph(0.4, 0.75)
                transform: Translate { y: 16 * (1 - root.ph(0.4, 0.75)) }
                MouseArea {
                    anchors.fill: parent
                    enabled: userModel.count > 1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.userIndex = (root.userIndex + 1) % userModel.count; pwd.forceActiveFocus(); }
                }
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
                    Keys.onPressed: {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.submit(); event.accepted = true; }
                        else if (event.key === Qt.Key_Escape) { text = ""; event.accepted = true; }
                        else if (event.key === Qt.Key_Left && userModel.count > 1) { root.userIndex = (root.userIndex + userModel.count - 1) % userModel.count; event.accepted = true; }
                        else if (event.key === Qt.Key_Right && userModel.count > 1) { root.userIndex = (root.userIndex + 1) % userModel.count; event.accepted = true; }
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
                MouseArea { anchors.fill: parent; onClicked: pwd.forceActiveFocus() }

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
                text: root.busy ? "checking…" : root.fail ? "wrong password · try again" : "enter password"
                font.family: fMono.name
                font.pixelSize: 12
                font.letterSpacing: 1.7
                font.capitalization: Font.AllUppercase
                color: root.fail ? root.red : root.grey
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 44
            y: 36
            spacing: 24
            opacity: root.ph(0.45, 0.85)
            Text {
                text: root.sessionName()
                font.family: fMono.name
                font.pixelSize: 12
                font.letterSpacing: 1.7
                font.capitalization: Font.AllUppercase
                color: root.grey
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    enabled: sessionModel.count > 1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.sessionIndex = (root.sessionIndex + 1) % sessionModel.count; pwd.forceActiveFocus(); }
                }
            }
            Text {
                visible: keyboard.layouts.length > 0
                text: keyboard.layouts.length > 0 ? keyboard.layouts[keyboard.currentLayout].shortName : ""
                font.family: fMono.name
                font.pixelSize: 12
                font.letterSpacing: 1.7
                font.capitalization: Font.AllUppercase
                color: root.grey
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length; pwd.forceActiveFocus(); }
                }
            }
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 44
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 44
            spacing: 28
            opacity: root.ph(0.45, 0.85)
            Text {
                visible: sddm.canSuspend
                text: "sleep"
                font.family: fMono.name; font.pixelSize: 12; font.letterSpacing: 1.7; font.capitalization: Font.AllUppercase
                color: m1.containsMouse ? root.fg : root.grey
                MouseArea { id: m1; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sddm.suspend() }
            }
            Text {
                visible: sddm.canReboot
                text: "restart"
                font.family: fMono.name; font.pixelSize: 12; font.letterSpacing: 1.7; font.capitalization: Font.AllUppercase
                color: m2.containsMouse ? root.fg : root.grey
                MouseArea { id: m2; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sddm.reboot() }
            }
            Text {
                visible: sddm.canPowerOff
                text: "shut down"
                font.family: fMono.name; font.pixelSize: 12; font.letterSpacing: 1.7; font.capitalization: Font.AllUppercase
                color: m3.containsMouse ? root.fg : root.grey
                MouseArea { id: m3; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sddm.powerOff() }
            }
        }
    }
}
