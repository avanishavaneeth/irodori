// Material 3 state layer: hover 8%, pressed 12%. Visual only, takes no input.
import QtQuick

Rectangle {
    property color tint: M3.surfaceText
    property bool hovered: false
    property bool pressed: false

    anchors.fill: parent
    color: tint
    opacity: pressed ? 0.12 : (hovered ? 0.08 : 0)
    Behavior on opacity { NumberAnimation { duration: 100 } }
}
