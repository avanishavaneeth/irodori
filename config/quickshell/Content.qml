import QtQuick
import "."

// Lock-screen content: centered password cross + preserved side elements.
// All colours come from Theme/Colors/M3 tokens (no hard-coded hex).
Item {
    id: root

    property real u: Math.max(0.5, Math.min(height / 900, width / 1600))
    property string fontFamily: "JetBrainsMono Nerd Font"
    property string userName: ""
    property string headerText: "Session locked"
    property string buttonText: "UNLOCK"
    // [{ id, glyph, title, sub, active }]
    property var tiles: []
    property bool busy: false
    property bool failed: false

    // palette bindings (defaults map to Theme tokens; LockScreen can override)
    property color ink: Theme.cFg
    property color inkText: Theme.cBg
    property color glass: Theme.cSurface2
    property color muted: Theme.cLabel2
    property color pill: Theme.cFill3
    property color pillText: Theme.cFg
    property color fieldColor: Theme.cFill2
    property color errorColor: Theme.cDanger
    property color accent: Theme.cOnWallAccent

    signal submitted(string password)
    signal tileClicked(string id)
    signal userClicked()

    function focusInput() { input.forceActiveFocus() }
    function clear() { input.text = "" }
    function shake() { input.text = ""; failed = true; shakeAnim.restart() }
    function submit() { if (input.text.length > 0 && !busy) submitted(input.text) }

    NumberAnimation on opacity { from: 0; to: 1; duration: 700; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel }

    // ---- background veil for legibility (themed, no fixed color) ----
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.cBg, 0.18)
    }

    // ---- top bar: date/time + status ----
    Row {
        id: topBar
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 44 * root.u
        spacing: 18 * root.u

        Text {
            id: clockText
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatTime(clockTick.now, "hh:mm")
            color: Theme.cFg
            font.pixelSize: 28 * root.u
            font.weight: Font.DemiBold
            font.family: root.fontFamily
        }

        Rectangle {
            width: 1
            height: 18 * root.u
            radius: 1
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.alpha(Theme.cLabel2, 0.45)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(clockTick.now, "dddd, MMM d").toUpperCase()
            color: Theme.cLabel2
            font.pixelSize: 12 * root.u
            font.weight: Font.DemiBold
            font.letterSpacing: 1.4 * root.u
            font.family: root.fontFamily
        }
    }

    // ---- left side: user / session identity ----
    Column {
        anchors.left: parent.left
        anchors.leftMargin: 56 * root.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10 * root.u

        Text {
            text: root.headerText.toUpperCase()
            color: Theme.alpha(Theme.cLabel2, 0.9)
            font.pixelSize: 11 * root.u
            font.weight: Font.DemiBold
            font.letterSpacing: 2.2 * root.u
            font.family: root.fontFamily
        }

        Text {
            text: root.userName.length > 0 ? root.userName : "user"
            color: Theme.cFg
            font.pixelSize: 34 * root.u
            font.weight: Font.Light
            font.family: root.fontFamily
        }

        Rectangle {
            width: 120 * root.u
            height: 2 * root.u
            radius: 1
            color: Theme.alpha(Theme.cOnWallAccent, 0.65)
        }

        Row {
            spacing: 8 * root.u
            anchors.left: parent.left
            anchors.leftMargin: 2 * root.u
            topPadding: 6 * root.u

            Rectangle {
                width: 7 * root.u
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: root.failed ? Theme.cDanger : Theme.cOnWallAccent
                SequentialAnimation on scale {
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.6; duration: 900; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.inOut }
                    NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.inOut }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.failed ? "Wrong password, try again" : (root.busy ? "Unlocking..." : "Enter password")
                color: root.failed ? Theme.cDanger : Theme.cLabel2
                font.pixelSize: 12 * root.u
                font.letterSpacing: 0.8 * root.u
                font.family: root.fontFamily
            }
        }
    }

    // ---- center: cross password grid ----
    Item {
        id: centerBlock
        anchors.centerIn: parent
        width: cross.implicitWidth
        height: cross.implicitHeight + hint.height + 26 * root.u

        PasswordCross {
            id: cross
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            u: root.u
            fontFamily: root.fontFamily
            charCount: input.text.length
            busy: root.busy
            failed: root.failed
        }

        // Hidden real input: keeps PAM flow intact (no visual text field).
        TextInput {
            id: input
            anchors.centerIn: cross
            width: 1
            height: 1
            opacity: 0
            echoMode: TextInput.Password
            passwordCharacter: "•"
            enabled: !root.busy
            focus: true
            onAccepted: root.submit()
            onTextChanged: root.failed = false
        }

        Text {
            id: hint
            anchors.top: cross.bottom
            anchors.topMargin: 22 * root.u
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.busy ? "VERIFYING" : (input.text.length > 0 ? "PRESS ENTER TO UNLOCK" : "TYPE YOUR PASSWORD")
            color: Theme.alpha(Theme.cLabel2, root.busy ? 0.9 : 0.7)
            font.pixelSize: 10 * root.u
            font.weight: Font.DemiBold
            font.letterSpacing: 2.0 * root.u
            font.family: root.fontFamily
        }

        transform: Translate { id: shakeT }
    }

    // ---- right side: quick actions / power (preserved) ----
    Column {
        anchors.right: parent.right
        anchors.rightMargin: 56 * root.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14 * root.u

        Text {
            anchors.right: parent.right
            text: "QUICK SETTINGS"
            color: Theme.alpha(Theme.cLabel2, 0.85)
            font.pixelSize: 10 * root.u
            font.weight: Font.DemiBold
            font.letterSpacing: 2.0 * root.u
            font.family: root.fontFamily
        }

        Grid {
            columns: 2
            spacing: 12 * root.u

            Repeater {
                model: root.tiles
                delegate: Tile {
                    required property var modelData
                    u: root.u
                    fontFamily: root.fontFamily
                    ink: Theme.cOnWallAccent
                    inkText: Theme.cBg
                    glass: Theme.cSurface2
                    muted: Theme.cLabel2
                    glyph: modelData.glyph
                    title: modelData.title
                    subtitle: modelData.sub
                    active: !!modelData.active
                    onClicked: root.tileClicked(modelData.id)
                }
            }
        }

        // Unlock affordance (kept for mouse/touch; Enter still works)
        Rectangle {
            anchors.right: parent.right
            width: 210 * root.u
            height: 44 * root.u
            radius: height / 2
            color: Theme.alpha(Theme.cOnWallAccent, root.busy ? 0.45 : 0.18)
            border.width: 1
            border.color: Theme.alpha(Theme.cOnWallAccent, 0.55)
            scale: bma.pressed ? 0.97 : (bma.containsMouse ? 1.02 : 1.0)
            Behavior on scale { SpringAnimation { spring: 4.2; damping: 0.3; mass: 0.7 } }
            Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }

            Text {
                anchors.centerIn: parent
                text: root.busy ? "UNLOCKING..." : (root.buttonText + "  →")
                color: Theme.cFg
                font.pixelSize: 12 * root.u
                font.weight: Font.DemiBold
                font.letterSpacing: 1.8 * root.u
                font.family: root.fontFamily
            }
            MouseArea {
                id: bma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.submit()
            }
        }
    }

    // ---- bottom hint: Wi-Fi/power context (preserved as subtle status) ----
    Row {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 28 * root.u
        spacing: 18 * root.u

        Text {
            text: "󰖩  Wi-Fi"
            color: Theme.alpha(Theme.cLabel2, 0.7)
            font.pixelSize: 11 * root.u
            font.family: root.fontFamily
        }
        Text {
            text: "•"
            color: Theme.alpha(Theme.cLabel2, 0.35)
            font.pixelSize: 11 * root.u
            font.family: root.fontFamily
        }
        Text {
            text: "⏻  Power"
            color: Theme.alpha(Theme.cLabel2, 0.7)
            font.pixelSize: 11 * root.u
            font.family: root.fontFamily
        }
    }

    // ---- clock tick ----
    Timer {
        id: clockTick
        property date now: new Date()
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: now = new Date()
    }

    // ---- failure shake (gentle, themed error feedback) ----
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: shakeT; property: "x"; to: -10 * root.u; duration: 45; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.accel }
        NumberAnimation { target: shakeT; property: "x"; to:  10 * root.u; duration: 70; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.inOut }
        NumberAnimation { target: shakeT; property: "x"; to:  -7 * root.u; duration: 60; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.inOut }
        NumberAnimation { target: shakeT; property: "x"; to:   7 * root.u; duration: 60; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.inOut }
        NumberAnimation { target: shakeT; property: "x"; to:   0;        duration: 90; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel }
    }
}
