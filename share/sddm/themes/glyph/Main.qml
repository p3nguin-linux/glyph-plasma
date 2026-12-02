import QtQuick 2.15

// S
Item {
    Loader {
        id: ld
        anchors.fill: parent
        focus: true
        source: String(config.style) === "2" ? "Style2.qml" : "Style1.qml"
        onStatusChanged: {
            if (status === Loader.Error && String(source).indexOf("Style2") >= 0) {
                console.warn("glyph-sddm: Style2.qml no cargo, uso el estilo 1");
                source = "Style1.qml";
            }
        }
        onLoaded: item.forceActiveFocus()
    }
}
