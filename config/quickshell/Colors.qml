pragma Singleton
import Quickshell
import QtQuick

Singleton {
    property color bg: Theme.cBg
    property color fg: Theme.cFg

    property color label: Theme.cLabel
    property color label2: Theme.cLabel2

    property color wallAccent: Theme.cOnWallAccent

    property color fill2: Theme.cFill2
    property color fill3: Theme.cFill3

    property color hairline: Theme.cHairline
    property color surface2: Theme.cSurface2

    property color notchColor: Theme.cNotchColor

    function notchTint(value) {
        return value
    }
}
