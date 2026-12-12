// M3.qml - Material 3 tokens, derived from the Theme palette so they follow Matugen.
// Text colours are named xxxText because QML treats "onXxx" as a signal handler.
pragma Singleton
import Quickshell
import QtQuick

Singleton {
    readonly property string font: Appearance.font

    readonly property color surface:              Theme.cBg
    readonly property color surfaceContainer:     Theme.cFill3
    readonly property color surfaceContainerHigh: Theme.cSurface2
    readonly property color surfaceText:          Theme.cFg
    readonly property color surfaceVariantText:   Theme.cLabel2
    readonly property color outline:              Theme.cLabel2
    readonly property color outlineVariant:       a(Theme.cLabel2, 0.35)

    readonly property color primary:     Theme.cOnWallAccent
    readonly property color primaryText: Theme.cBg
    readonly property color primaryContainer:
        Qt.tint(Theme.cSurface2, a(Theme.cOnWallAccent, 0.30))
    readonly property color primaryContainerText: Theme.cFg

    readonly property color error:     Theme.cDanger
    readonly property color errorText: Theme.cOnDanger

    // M3 shape scale
    readonly property int cornerXS: Theme.r(4)
    readonly property int cornerS: Theme.r(8)
    readonly property int cornerM: Theme.r(12)
    readonly property int cornerL: Theme.r(16)
    readonly property int cornerXL: Theme.r(28)

    readonly property int grid: 8      // drag / resize snap step (px)

    function a(c, alpha) { return Qt.rgba(c.r, c.g, c.b, alpha) }
}
