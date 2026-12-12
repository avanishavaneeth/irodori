// BatteryWidget.qml - battery level as dots or as a cell.
//
//   Idle         a laptop icon sits where the number goes
//   Hover / tap  the percentage appears; tap also drains and refills the level
//   Right-click  switch look: dot ring <-> segmented cell
//   Hover        dots / segments swell toward the pointer
//   Charging     a bolt breathes and a bright dot chases around; low charge pulses red
// Reads scripts/sysinfo.py (only runs while a Battery card exists).
import Quickshell
import Quickshell.Io
import QtQuick
import "."

Item {
    id: w
    property var host: null
    property int variant: 0                 // 0 ring, 1 cell
    signal variantEdited(int v)

    property var s: ({ battery: null, charging: false })
    readonly property bool hasBat: s.battery !== null && s.battery !== undefined
    readonly property real level: hasBat ? s.battery : 100
    readonly property bool charging: hasBat && s.charging && level < 100
    readonly property bool low: hasBat && level <= 20 && !s.charging
    readonly property color tone: low ? NothingStyle.red : NothingStyle.white

    Process {
        running: true
        command: ["python3", "-u", Quickshell.shellDir + "/scripts/sysinfo.py"]
        stdout: SplitParser {
            onRead: data => { try { w.s = JSON.parse(data) } catch (e) {} }
        }
    }

    // value the dots actually show: drains on tap, refills with a long glide
    property real shownLevel: level
    Behavior on shownLevel { NumberAnimation { duration: 900
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
    property bool refilling: false
    function sweep() {
        refilling = true
        shownLevel = 0
        refillTimer.restart()
    }
    Timer { id: refillTimer; interval: 260; onTriggered: { w.refilling = false; w.shownLevel = w.level } }

    property real mx: -1000
    property real my: -1000
    property bool hot: false
    property real hotv: hot ? 1 : 0
    Behavior on hotv { NumberAnimation { duration: 240 } }
    property real chase: 0
    NumberAnimation on chase { from: 0; to: 1; duration: 2400; loops: Animation.Infinite; running: w.charging }

    readonly property real side: Math.min(width, height)

    // percentage shows while hovered, and lingers briefly after a tap (touch screens)
    readonly property bool peek: hot || peekTimer.running
    Timer { id: peekTimer; interval: 2000 }
    // set to an image path (file:///...) to use your own logo instead of the drawn laptop
    property string logoSource: ""

    component LaptopLogo: Item {
        id: logo
        property real size: 48
        property color ink: "white"
        property string source: ""
        width: size; height: size * 0.66
        Image {
            visible: logo.source !== ""
            anchors.fill: parent
            source: logo.source
            fillMode: Image.PreserveAspectFit
            sourceSize.height: Math.round(logo.height * 2)
        }
        Rectangle {                              // screen
            visible: logo.source === ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: logo.size * 0.82; height: logo.size * 0.57
            radius: logo.size * 0.07
            color: "transparent"
            border.width: Math.max(2, logo.size * 0.09); border.color: logo.ink
        }
        Rectangle {                              // base
            visible: logo.source === ""
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: logo.size; height: Math.max(2, logo.size * 0.09)
            radius: height / 2
            color: logo.ink
        }
    }

    // laptop and percentage share one spot and cross-fade
    component Readout: Item {
        id: ro
        property bool peek: false
        property color tone: "white"
        property string value: ""
        property bool showUnit: true
        property string logoSource: ""
        property real numSize: 40
        property real unitSize: 14
        property real unitDrop: 4
        property real discSize: 90
        property color ink: "white"
        width: Math.max(num.width, discSize); height: num.height
        Rectangle {                              // soft disc with the laptop on it
            anchors.centerIn: parent
            width: ro.discSize; height: width; radius: width / 2
            color: NothingStyle.a(ro.ink, 0.1)
            opacity: ro.peek ? 0 : 1
            scale: ro.peek ? 0.6 : 1
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 380
                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
            LaptopLogo {
                anchors.centerIn: parent
                size: ro.discSize * 0.51
                ink: ro.ink
                source: ro.logoSource
            }
        }
        Row {
            id: num
            anchors.centerIn: parent
            spacing: 2
            opacity: ro.peek ? 1 : 0
            scale: ro.peek ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 380
                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
            Text {
                text: ro.value
                font.family: NothingStyle.numFont; font.weight: Font.Black
                font.pixelSize: ro.numSize
                color: ro.tone
            }
            Text {
                visible: ro.showUnit
                text: "%"
                font.family: NothingStyle.numFont; font.weight: Font.DemiBold
                font.pixelSize: ro.unitSize
                color: NothingStyle.dim
                topPadding: ro.unitDrop
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: m => { w.mx = m.x; w.my = m.y }
        onEntered: w.hot = true
        onExited: { w.hot = false; w.mx = -1000; w.my = -1000 }
        onPressed: m => {
            if (m.button === Qt.RightButton) { w.variant = (w.variant + 1) % 2; w.variantEdited(w.variant) }
            peekTimer.restart()
            w.sweep()
        }
    }

    // ============================== 0: dot ring ==================================================
    Item {
        id: ringBox
        visible: w.variant === 0
        anchors.centerIn: parent
        width: w.side; height: w.side
        Repeater {
            model: ringBox.visible ? 48 : 0
            Rectangle {
                id: dot
                required property int index
                readonly property real a: index / 48 * Math.PI * 2
                readonly property real r: ringBox.width * 0.4
                readonly property real bx: ringBox.width / 2 + Math.sin(a) * r
                readonly property real by: ringBox.height / 2 - Math.cos(a) * r
                readonly property real gx: bx + (ringBox.parent.width - ringBox.width) / 2
                readonly property real gy: by + (ringBox.parent.height - ringBox.height) / 2
                readonly property real dd: Math.sqrt((gx - w.mx) * (gx - w.mx) + (gy - w.my) * (gy - w.my)) / w.side
                readonly property bool lit: (index + 0.5) / 48 * 100 <= w.shownLevel
                readonly property real head: ((index / 48) - w.chase + 1) % 1
                width: ringBox.width * 0.034; height: width; radius: width / 2
                x: bx - width / 2; y: by - height / 2
                color: lit ? (w.charging && head > 0.92 ? NothingStyle.red : w.tone)
                           : NothingStyle.a(NothingStyle.white, 0.12)
                Behavior on color { ColorAnimation { duration: 200 } }
                scale: (lit ? 1 : 0.7) * (1 + 1.5 * w.hotv * Math.exp(-dd * dd * 60))
                Behavior on scale { NumberAnimation { duration: 380
                    easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
            }
        }
        Readout {
            anchors.centerIn: parent
            peek: w.peek
            tone: w.tone
            value: w.hasBat ? Math.round(w.level) : "AC"
            showUnit: w.hasBat
            logoSource: w.logoSource
            numSize: ringBox.width * 0.26
            unitSize: ringBox.width * 0.09
            unitDrop: ringBox.width * 0.08
            discSize: ringBox.width * 0.46
            ink: w.low ? NothingStyle.red : M3.surfaceText
        }
        Text {
            visible: w.charging
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: ringBox.width * 0.2 }
            text: "\uf0e7"
            font.family: M3.font; font.pixelSize: ringBox.width * 0.09
            color: NothingStyle.red
            scale: 1 + Math.sin(w.chase * Math.PI * 2) * 0.18
        }
    }

    // ============================== 1: segmented cell ============================================
    Item {
        id: cellBox
        visible: w.variant === 1
        anchors.fill: parent
        readonly property real bh: Math.min(width * 0.84 * 0.36, height * 0.22)
        readonly property real bw: bh / 0.36
        Column {
            anchors.centerIn: parent
            spacing: cellBox.bh * 0.28
            Readout {
                anchors.horizontalCenter: parent.horizontalCenter
                peek: w.peek
                tone: w.tone
                value: w.hasBat ? Math.round(w.level) : "AC"
                showUnit: w.hasBat
                logoSource: w.logoSource
                numSize: cellBox.bh * 1.05
                unitSize: cellBox.bh * 0.4
                unitDrop: cellBox.bh * 0.12
                discSize: cellBox.bh * 1.4
                ink: w.low ? NothingStyle.red : M3.surfaceText
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: cellBox.bh * 0.05
                Rectangle {
                    id: body
                    width: cellBox.bw; height: cellBox.bh
                    radius: cellBox.bh * 0.28
                    color: "transparent"
                    border.width: 2; border.color: NothingStyle.a(NothingStyle.white, 0.35)
                    Row {
                        anchors { fill: parent; margins: cellBox.bh * 0.1 }
                        spacing: cellBox.bh * 0.07
                        Repeater {
                            model: 10
                            Rectangle {
                                id: seg
                                required property int index
                                readonly property real segW: (body.width - cellBox.bh * 0.2 - cellBox.bh * 0.07 * 9) / 10
                                readonly property bool lit: (index + 0.5) * 10 <= w.shownLevel
                                readonly property real head: ((index / 10) - w.chase + 1) % 1
                                width: segW; height: parent.height
                                radius: cellBox.bh * 0.14
                                color: lit ? (w.charging && head > 0.8 ? NothingStyle.red : w.tone)
                                           : NothingStyle.a(NothingStyle.white, 0.1)
                                Behavior on color { ColorAnimation { duration: 200 } }
                                scale: lit ? 1 : 0.8
                                transformOrigin: Item.Bottom
                                Behavior on scale { NumberAnimation { duration: 420
                                    easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
                                // hop when the pointer passes over
                                property real hop: 0
                                y: -hop * cellBox.bh * 0.14
                                HoverHandler { onHoveredChanged: if (hovered) hopAnim.restart() }
                                SequentialAnimation {
                                    id: hopAnim
                                    NumberAnimation { target: seg; property: "hop"; to: 1; duration: 90 }
                                    NumberAnimation { target: seg; property: "hop"; to: 0; duration: 560
                                        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring }
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.verticalCenter: body.verticalCenter
                    width: cellBox.bh * 0.1; height: cellBox.bh * 0.4
                    radius: width / 2
                    color: NothingStyle.a(NothingStyle.white, 0.35)
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: w.charging
                text: "\uf0e7"
                font.family: M3.font; font.pixelSize: cellBox.bh * 0.4
                color: NothingStyle.red
                scale: 1 + Math.sin(w.chase * Math.PI * 2) * 0.2
            }
        }
    }
}
