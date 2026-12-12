// Motion.qml - the one place that defines how everything in the shell moves.
//
// Every animation in the config uses these curves instead of QML's built-ins
// (which are either linear or have a harsh, short tail). They are cubic Beziers
// written as [x1, y1, x2, y2, 1, 1] for `easing.bezierCurve`:
//
//     easing.type: Easing.BezierSpline
//     easing.bezierCurve: Motion.decel
//
// Tweak a curve here and the whole shell follows.
pragma Singleton
import Quickshell
import QtQuick

Singleton {
    // Things arriving / settling: leaves fast, glides to a long soft stop.
    readonly property var decel: [0.05, 0.7, 0.1, 1.0, 1, 1]
    // Things leaving: eases away, then accelerates out of the way.
    readonly property var accel: [0.3, 0.0, 0.8, 0.15, 1, 1]
    // Things travelling across the screen: smooth start AND smooth stop.
    readonly property var inOut: [0.2, 0.0, 0.0, 1.0, 1, 1]
    // Pops: overshoots by roughly 8-10% and settles (a soft spring, not a bounce).
    readonly property var spring: [0.38, 1.21, 0.22, 1.0, 1, 1]
    // Big surfaces (panels opening / closing): fast departure, very long settle.
    readonly property var panelDecel: [0.05, 0.7, 0.1, 1.0, 1, 1]
    readonly property var panelAccel: [0.3, 0.0, 0.8, 0.15, 1, 1]

    // Overshoot for Easing.OutBack where one is used (QML's default is a harsh 1.7).
    readonly property real overshoot: 0.8

    // Panel open / close times (MorphReveal). Longer than before so the motion reads as fluid.
    readonly property int panelOpenMs: 540
    readonly property int panelCloseMs: 260
    readonly property int handoffOpenMs: 640
    readonly property int handoffCloseMs: 300
}
