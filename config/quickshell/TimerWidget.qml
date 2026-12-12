// TimerWidget.qml - countdown timer.
//
//   Tap the time   (while stopped) next preset: 1, 3, 5, 10, 15, 25, 45, 60 min
//   Scroll         (while stopped) add / remove a minute
//   Play / pause   start, pause, resume          Reset   back to the full time
//   +1:00          add a minute (also while running)
//   Right-click    ring <-> dot ring
// It keeps running if the shell restarts (the end time is saved in desktop-widgets.json),
// and sends a desktop notification + sound when it reaches zero.
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import "."

Item {
    id: w
    property var host: null
    property int variant: 0                  // 0 ring, 1 dots
    property string src: ""                  // saved state
    signal variantEdited(int v)
    signal srcEdited(string s)

    readonly property var presets: [60, 180, 300, 600, 900, 1500, 2700, 3600]

    property int dur: 300                    // chosen length, seconds
    property real endAt: 0                   // epoch ms while running, else 0
    property real leftS: 300                 // seconds left while stopped
    property real now: Date.now()
    property bool done: false
    property bool loaded: false

    readonly property bool running: endAt > 0
    readonly property real remain: running ? Math.max(0, (endAt - now) / 1000) : leftS
    readonly property real frac: dur > 0 ? Math.min(1, remain / dur) : 0
    readonly property bool fresh: !running && !done && Math.abs(leftS - dur) < 0.5

    function fmt(s) {
        var t = Math.ceil(s - 0.001)
        var h = Math.floor(t / 3600), m = Math.floor((t % 3600) / 60), x = t % 60
        var pad = function (n) { return (n < 10 ? "0" : "") + n }
        return h > 0 ? h + ":" + pad(m) + ":" + pad(x) : pad(m) + ":" + pad(x)
    }

    function save() { w.srcEdited(JSON.stringify({ dur: dur, end: endAt, left: leftS })) }

    onSrcChanged: {
        if (loaded || src === "") return
        loaded = true
        try {
            var o = JSON.parse(src)
            if (o.dur > 0) dur = o.dur
            leftS = o.left >= 0 ? o.left : dur
            if (o.end > 0) {
                if (o.end > Date.now()) { endAt = o.end; now = Date.now() }
                else { endAt = 0; leftS = 0; done = true }
            }
        } catch (e) {}
    }

    function start() {
        if (leftS <= 0.5) leftS = dur
        done = false
        now = Date.now()
        endAt = now + leftS * 1000
        save()
    }
    function pause() { leftS = remain; endAt = 0; save() }
    function toggle() { if (running) pause(); else start() }
    function reset() { endAt = 0; done = false; leftS = dur; save() }
    function setDur(s) {
        dur = Math.max(60, Math.min(36000, s))
        if (!running) { leftS = dur; done = false }
        save()
    }
    function addMinute() {
        if (running) { endAt += 60000; dur += 60 } else setDur(dur + 60)
        save()
    }
    function nextPreset() {
        for (var i = 0; i < presets.length; i++)
            if (presets[i] > dur) { setDur(presets[i]); return }
        setDur(presets[0])
    }
    function finish() {
        endAt = 0; leftS = 0; done = true
        save()
        bell.running = false
        bell.running = true
    }

    Timer {
        interval: 100; repeat: true; running: w.running
        onTriggered: { w.now = Date.now(); if (w.now >= w.endAt) w.finish() }
    }
    Process {
        id: bell
        command: ["sh", "-c",
            "notify-send -a Timer -u critical 'Timer finished' \"$1 elapsed\" 2>/dev/null; "
            + "for f in /usr/share/sounds/freedesktop/stereo/complete.oga /usr/share/sounds/freedesktop/stereo/bell.oga; do "
            + "[ -f \"$f\" ] && { paplay \"$f\" 2>/dev/null || pw-play \"$f\" 2>/dev/null; break; }; done; true",
            "sh", w.fmt(w.dur)]
    }

    // flashing while finished
    property real pulse: 0
    SequentialAnimation on pulse {
        running: w.done
        loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 520; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 520; easing.type: Easing.InOutSine }
    }

    // ---- layout -------------------------------------------------------------------------------
    readonly property real pad: 16
    readonly property bool wide: width > height * 1.35
    readonly property real ring: wide ? height - pad * 2 : Math.max(60, Math.min(width - pad * 2, height - pad * 2 - 54))
    readonly property color tone: done ? M3.error : M3.primary

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onPressed: { w.variant = (w.variant + 1) % 2; w.variantEdited(w.variant) }
        onWheel: wh => { if (!w.running) w.setDur(w.dur + (wh.angleDelta.y > 0 ? 60 : -60)) }
    }

    Item {
        id: dial
        width: w.ring; height: w.ring
        x: w.wide ? w.pad : (w.width - width) / 2
        y: w.wide ? (w.height - height) / 2 : w.pad
        opacity: w.done ? 0.55 + 0.45 * (1 - w.pulse) : 1

        // ring
        Shape {
            visible: w.variant === 0
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4
            ShapePath {
                strokeColor: M3.surfaceContainerHigh
                strokeWidth: dial.width * 0.085
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: dial.width / 2; centerY: dial.height / 2
                    radiusX: dial.width * 0.43; radiusY: dial.height * 0.43
                    startAngle: -90; sweepAngle: 359.9
                }
            }
            ShapePath {
                strokeColor: w.tone
                strokeWidth: dial.width * 0.085
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: dial.width / 2; centerY: dial.height / 2
                    radiusX: dial.width * 0.43; radiusY: dial.height * 0.43
                    startAngle: -90; sweepAngle: Math.max(0.1, 359.9 * w.frac)
                }
            }
        }
        // dot ring
        Repeater {
            model: w.variant === 1 ? 60 : 0
            Rectangle {
                required property int index
                readonly property real a: index / 60 * Math.PI * 2
                readonly property bool lit: index < Math.ceil(w.frac * 60 - 0.001)
                width: dial.width * (index % 5 === 0 ? 0.044 : 0.03); height: width; radius: width / 2
                x: dial.width / 2 + Math.sin(a) * dial.width * 0.43 - width / 2
                y: dial.height / 2 - Math.cos(a) * dial.height * 0.43 - height / 2
                color: lit ? w.tone : NothingStyle.a(M3.surfaceText, 0.14)
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }

        // time + caption
        Column {
            anchors.centerIn: parent
            spacing: 0
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: w.done ? "Done" : w.fmt(w.remain)
                font.family: NothingStyle.numFont; font.weight: Font.Bold
                font.pixelSize: dial.width * (w.done ? 0.2 : (w.remain >= 3600 ? 0.17 : 0.235))
                color: w.done ? M3.error : M3.surfaceText
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: w.running ? "ends " + Qt.formatDateTime(new Date(w.endAt), "h:mm")
                    : (w.fresh ? "tap to change" : (w.done ? "tap reset" : "paused"))
                font.family: M3.font; font.pixelSize: Math.max(9, dial.width * 0.075)
                color: M3.surfaceVariantText
            }
        }
        MouseArea {
            anchors.centerIn: parent
            width: parent.width * 0.7; height: parent.height * 0.5
            cursorShape: w.running ? Qt.ArrowCursor : Qt.PointingHandCursor
            onPressed: { if (w.done) w.reset(); else if (!w.running) w.nextPreset() }
        }
    }

    Row {
        id: btns
        spacing: 10
        x: w.wide ? w.ring + w.pad * 2 + (w.width - w.ring - w.pad * 3 - width) / 2 : (w.width - width) / 2
        y: w.wide ? (w.height - height) / 2 : w.height - w.pad - height
        M3Button { glyph: "\uf01e"; onClicked: w.reset() }
        M3Button {
            width: 56; primary: true
            glyph: w.running ? "\uf04c" : "\uf04b"
            onClicked: w.toggle()
        }
        M3Button { label: "+1:00"; width: 58; fontSize: 12; onClicked: w.addMinute() }
    }
}
