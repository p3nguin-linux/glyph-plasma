import QtQuick

// M
ShaderEffect {
    property real step: 5
    readonly property real pitch: step
    property bool circle: false
    readonly property real circ: circle ? 1 : 0
    readonly property size size: Qt.size(width, height)
    fragmentShader: Qt.resolvedUrl("shaders/dots.frag.qsb")
}
