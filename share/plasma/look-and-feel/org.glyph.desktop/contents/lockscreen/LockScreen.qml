import QtQuick

// P
Rectangle {
    id: host
    color: "#000000"
    Component.onCompleted: console.warn("glyph-lock: cargado")

    LoginConfig { id: lc }
    Loader {
        id: full
        anchors.fill: parent
        focus: true
        source: String(lc.style) === "2" ? "GlyphLock2.qml" : "GlyphLock.qml"
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("glyph-lock: GlyphLock.qml no cargó, uso la versión simple");
                lite.source = "GlyphLockLite.qml";
            }
        }
        onLoaded: item.forceActiveFocus()
    }
    Loader {
        id: lite
        anchors.fill: parent
        onLoaded: item.forceActiveFocus()
    }
}
