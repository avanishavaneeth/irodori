import QtQuick

// Stacked HH / MM digits. Every digit rides a travelling sine wave,
// wobbles a little, and pops with a springy bounce when it changes.
Item {
    id: root

    property color color: "#1d4739"
    property string fontFamily: "JetBrainsMono Nerd Font"
    property real pixelSize: 200
    property real amplitude: pixelSize * 0.06
    property bool use24h: true

    property real phase: 0
    property date now: new Date()

    readonly property string digits: Qt.formatTime(now, use24h ? "HHmm" : "hhmm")
    readonly property real cellW: pixelSize * 0.64
    readonly property real cellH: pixelSize * 0.92

    implicitWidth: cellW * 2
    implicitHeight: cellH * 2

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    NumberAnimation on phase {
        from: 0
        to: Math.PI * 2
        duration: 3200
        loops: Animation.Infinite
        running: true
    }

    Repeater {
        model: 4

        delegate: Text {
            id: d
            required property int index

            readonly property real w: root.phase + index * 0.85 + Math.floor(index / 2) * 0.9
            property real pop: 1

            width: root.cellW
            height: root.cellH
            x: (index % 2) * root.cellW
            y: Math.floor(index / 2) * root.cellH + Math.sin(w) * root.amplitude

            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.digits.charAt(index)
            color: root.color
            font.pixelSize: root.pixelSize
            font.weight: Font.Bold
            font.family: root.fontFamily

            transformOrigin: Item.Center
            rotation: Math.sin(w + 1.3) * 5
            scale: pop * (1 + Math.sin(w + 2.1) * 0.035)

            onTextChanged: popAnim.restart()

            NumberAnimation {
                id: popAnim
                target: d
                property: "pop"
                from: 1.3
                to: 1
                duration: 700
                easing.type: Easing.OutElastic
                easing.amplitude: 1.2
            }
        }
    }
}
