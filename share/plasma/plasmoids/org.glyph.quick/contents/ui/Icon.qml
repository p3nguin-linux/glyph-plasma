import QtQuick

// I
Text {
    readonly property real lead: -0.16 * font.pixelSize
    renderType: Text.NativeRendering
    font { family: Glyph.nfFamily; pixelSize: 19; hintingPreference: Font.PreferFullHinting }
    topPadding: lead
    bottomPadding: lead
    color: Glyph.fg
}
