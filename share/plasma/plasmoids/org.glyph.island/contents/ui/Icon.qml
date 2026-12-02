import QtQuick

// I
Text {
    readonly property real lead: -0.16 * font.pixelSize
    font { family: Glyph.nfFamily; pixelSize: 19 }
    topPadding: lead
    bottomPadding: lead
    color: Glyph.fg
}
