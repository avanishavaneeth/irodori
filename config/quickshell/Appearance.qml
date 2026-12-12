pragma Singleton
import Quickshell
import QtQuick

Singleton {
    readonly property string font: "JetBrains Mono Nerd Font"
    readonly property string fontClock: font

    readonly property int fsS: 12
    property int fsM: 13
    readonly property int fsL: 16

    readonly property int gapS: 6
    readonly property int gapM: 10
    readonly property int gapL: 14
    readonly property int pad: 16

    readonly property int radS: 10

    readonly property int mQuick: 130
    readonly property int mIn: 210
    readonly property int mOut: 110
    readonly property int mInScale: 320
    readonly property int animMed: 210

    function clockPixelSize(base) { return base }
    function clockNudge(base) { return 0 }
}
