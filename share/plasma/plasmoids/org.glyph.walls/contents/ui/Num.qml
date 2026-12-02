import QtQuick

// D
Text {
    property real px: 44
    property bool fit: false
    property bool snap: true
    readonly property real lead: -0.175 * font.pixelSize
    font { family: Glyph.dot; pixelSize: snap ? Math.max(20, Math.round(px / 10) * 10) : Math.max(20, Math.round(px)); weight: Font.Black; variableAxes: ({ "ROND": 100, "wght": 900 }) }
    fontSizeMode: fit ? Text.HorizontalFit : Text.FixedSize
    minimumPixelSize: 14
    topPadding: lead
    bottomPadding: lead
    color: Glyph.fg
}
