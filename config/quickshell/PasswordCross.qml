import QtQuick
import "."

// Centered plus/cross-shaped password entry grid.
// - Slot order is authoritative (diagram): character n lights tile n.
// - Visible layout expands 13 -> 17 -> 21 as password length grows.
// - Active (next) tile uses the theme accent; typed tiles use a soft themed surface + glyph.
// - Empty tiles are subtle outlined / low-opacity themed surfaces.
// - Motion uses SpringAnimation / Motion curves (no hard-coded colors).
Item {
    id: root

    // ---- public API ----
    property int charCount: 0
    property bool busy: false
    property bool failed: false
    property string fontFamily: "JetBrainsMono Nerd Font"
    property real u: 1

    // ---- ordered slot model (center-origin grid coords: row, col; +row = down, +col = right) ----
    // Index 0 => character/tile 1, etc. This is the exact diagram order.
    readonly property var slots: [
        { r: 0,  c: 0  }, // 1  (center)
        { r: -1, c: -1 }, // 2
        { r: -1, c: 1  }, // 3
        { r: 1,  c: 1  }, // 4
        { r: 1,  c: -1 }, // 5
        { r: 0,  c: -2 }, // 6
        { r: -2, c: 0  }, // 7
        { r: 0,  c: 2  }, // 8
        { r: 2,  c: 0  }, // 9
        { r: 0,  c: -1 }, // 10
        { r: -1, c: 0  }, // 11
        { r: 0,  c: 1  }, // 12
        { r: 1,  c: 0  }, // 13
        { r: 0,  c: -3 }, // 14 (17-state: left arm +1)
        { r: -3, c: 0  }, // 15 (17-state: top arm +1)
        { r: 0,  c: 3  }, // 16 (17-state: right arm +1)
        { r: 3,  c: 0  }, // 17 (17-state: bottom arm +1)
        { r: 0,  c: -4 }, // 18 (21-state: left arm +1 more)
        { r: -4, c: 0  }, // 19 (21-state: top arm +1 more)
        { r: 0,  c: 4  }, // 20 (21-state: right arm +1 more)
        { r: 4,  c: 0  }  // 21 (21-state: bottom arm +1 more)
    ]

    readonly property int visibleCount: charCount <= 13 ? 13 : (charCount <= 17 ? 17 : 21)
    readonly property int maxSlots: 21

    // ---- layout metrics ----
    property real tileSize: 44 * u
    property real gap: 10 * u
    readonly property real step: tileSize + gap
    readonly property real extent: 4 * step + tileSize   // covers 21-state span (-4..4)

    implicitWidth: extent
    implicitHeight: extent

    // Gentle ambient pulse on the whole grid (subtle, like the rest of the shell's life).
    property real breathe: 1.0
    SequentialAnimation on breathe {
        loops: Animation.Infinite
        running: !root.busy
        NumberAnimation { to: 1.01; duration: 1800; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.inOut }
        NumberAnimation { to: 1.0;  duration: 1800; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.inOut }
    }

    Repeater {
        model: root.maxSlots

        delegate: Item {
            id: slot
            required property int index
            readonly property int n: index + 1
            readonly property var coord: root.slots[index]
            readonly property bool inLayout: n <= root.visibleCount
            readonly property bool typed: n <= root.charCount
            readonly property bool active: inLayout && !typed && (n === root.charCount + 1) && !root.busy && !root.failed
            readonly property bool nextHidden: !inLayout && (n === root.charCount + 1)

            // Position relative to grid center.
            x: (root.extent - root.tileSize) / 2 + coord.c * root.step
            y: (root.extent - root.tileSize) / 2 + coord.r * root.step
            width: root.tileSize
            height: root.tileSize

            // Tiles "appear/expand" into place; hidden tiles shrink away.
            property real reveal: inLayout ? 1 : 0
            Behavior on reveal { SpringAnimation { spring: 3.2; damping: 0.26; mass: 0.8 } }

            opacity: reveal * (inLayout ? 1 : 0)
            scale: (inLayout ? 1 : 0.55) * (active ? 1.06 : 1.0) * root.breathe
            Behavior on scale { SpringAnimation { spring: 4.0; damping: 0.28; mass: 0.75 } }
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }

            // ---- tile body ----
            Rectangle {
                id: plate
                anchors.centerIn: parent
                width: parent.width
                height: parent.height
                radius: Theme.r(12)
                antialiasing: true

                color: slot.typed
                       ? Theme.alpha(Theme.cOnWallAccent, 0.18)
                       : (slot.active
                          ? Theme.cOnWallAccent
                          : Theme.alpha(Theme.cSurface2, 0.28))
                border.width: Math.max(1, Math.round(1.5 * root.u))
                border.color: root.failed
                              ? Theme.alpha(Theme.cDanger, slot.active ? 0.95 : 0.45)
                              : (slot.typed
                                 ? Theme.alpha(Theme.cOnWallAccent, 0.55)
                                 : (slot.active
                                    ? Theme.cOnWallAccent
                                    : Theme.alpha(Theme.cLabel2, 0.28)))

                Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                Behavior on border.color { ColorAnimation { duration: 160; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }

                // Soft inner highlight for depth (themed, no hard-coded color).
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Math.max(0, parent.radius - 1)
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.alpha(Theme.cHighlight, slot.active ? 0.16 : 0.06)
                }
            }

            // ---- typed-state icon/glyph (simple dot mark) ----
            Item {
                anchors.centerIn: parent
                width: parent.width
                height: parent.height
                opacity: slot.typed ? 1 : 0
                scale: slot.typed ? 1 : 0.4
                Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                Behavior on scale { SpringAnimation { spring: 4.2; damping: 0.30; mass: 0.7 } }

                Rectangle {
                    anchors.centerIn: parent
                    width: root.tileSize * 0.28
                    height: width
                    radius: width / 2
                    color: Theme.alpha(Theme.cOnWallAccent, 0.95)
                }
            }

            // ---- active/next marker ----
            Item {
                anchors.centerIn: parent
                width: parent.width
                height: parent.height
                opacity: slot.active ? 1 : 0
                scale: slot.active ? 1 : 0.5
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.28; mass: 0.65 } }

                Rectangle {
                    anchors.centerIn: parent
                    width: root.tileSize * 0.30
                    height: width
                    radius: width / 2
                    color: Theme.alpha(Theme.cBg, 0.92)
                }
            }

            // ---- subtle idle dot for empty (non-active) slots ----
            Rectangle {
                anchors.centerIn: parent
                width: root.tileSize * 0.12
                height: width
                radius: width / 2
                color: Theme.alpha(Theme.cLabel2, 0.35)
                opacity: (!slot.typed && !slot.active && slot.inLayout) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
            }
        }
    }
}
