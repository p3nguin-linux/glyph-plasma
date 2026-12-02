import QtQuick

// L
Item {
    id: gl
    LoginConfig { id: lc }
    Loader {
        id: glyph
        anchors.fill: parent
        focus: true
        source: String(lc.style) === "2" ? "GlyphLockUi2.qml" : "GlyphLockUi.qml"
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("glyph-lock: GlyphLockUi.qml falló, uso el bloqueo original");
                orig.source = "LockScreenUiOriginal.qml";
            }
        }
        onLoaded: { console.warn("glyph-lock: cargado"); item.forceActiveFocus(); }
    }
    Loader { id: orig; anchors.fill: parent }
}
