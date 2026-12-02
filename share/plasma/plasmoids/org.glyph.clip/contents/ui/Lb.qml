import QtQuick

// E
Text {
    property real px: 12
    property real u: 1
    readonly property real fs: Math.max(11, Math.round(px * u))
    renderType: Text.NativeRendering
    font { family: Glyph.mono; pixelSize: fs; letterSpacing: Math.round(fs * 0.14); capitalization: Font.AllUppercase; hintingPreference: Font.PreferFullHinting }
    color: Glyph.grey
}
