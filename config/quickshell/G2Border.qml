// G2Border - grouped "border" object used by G2Rect / G2ClipRect.
// A named type (instead of an anonymous QtObject) lets callers write
// `border.width: ...` and `border.color: ...`.
import QtQuick

QtObject {
    property real width: 0
    property color color: "black"
}
