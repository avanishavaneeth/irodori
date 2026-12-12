import QtQuick

// Pill-shaped quick-settings button. Icon wiggles on hover, body springs on press.
Item {
    id: root

    property string glyph: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property real u: 1
    property string fontFamily: "JetBrainsMono Nerd Font"

    property color ink: "#1d4739"
    property color inkText: "#f2f7f2"
    property color glass: "#d9e5dc"
    property color muted: "#5f7d6e"

    signal clicked()

    implicitWidth: 224 * u
    implicitHeight: 78 * u

    scale: ma.pressed ? 0.95 : (ma.containsMouse ? 1.04 : 1)
    Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.OutBack } }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.active ? root.ink : root.glass
        opacity: root.active ? 1 : 0.85
    }

    Rectangle {
        id: bubble
        width: root.height - 20 * root.u
        height: width
        radius: width / 2
        x: 10 * root.u
        anchors.verticalCenter: parent.verticalCenter
        color: root.active ? Qt.alpha(root.inkText, 0.2) : Qt.alpha(root.ink, 0.15)

        Text {
            id: glyphText
            anchors.centerIn: parent
            text: root.glyph
            font.pixelSize: 26 * root.u
            color: root.active ? root.inkText : root.ink
        }
    }

    Column {
        anchors.left: bubble.right
        anchors.leftMargin: 14 * root.u
        anchors.right: parent.right
        anchors.rightMargin: 14 * root.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2 * root.u

        Text {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
            font.pixelSize: 15 * root.u
            font.weight: Font.Bold
            font.letterSpacing: 1 * root.u
            font.family: root.fontFamily
            color: root.active ? root.inkText : root.ink
        }
        Text {
            width: parent.width
            text: root.subtitle
            elide: Text.ElideRight
            font.pixelSize: 10 * root.u
            font.letterSpacing: 1 * root.u
            font.family: root.fontFamily
            color: root.active ? Qt.alpha(root.inkText, 0.7) : root.muted
        }
    }

    SequentialAnimation {
        running: ma.containsMouse
        loops: Animation.Infinite
        onRunningChanged: if (!running) glyphText.rotation = 0
        NumberAnimation { target: glyphText; property: "rotation"; to: 14; duration: 140 }
        NumberAnimation { target: glyphText; property: "rotation"; to: -14; duration: 280 }
        NumberAnimation { target: glyphText; property: "rotation"; to: 0; duration: 140 }
        PauseAnimation { duration: 500 }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
