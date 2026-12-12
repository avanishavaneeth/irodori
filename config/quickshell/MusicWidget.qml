import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "."

// Standalone "now playing" panel. Spawns dynamically depending on Waybar's position:
//   qs ipc call musicwidget toggle
//
// Features
//   scroll album art = volume · right-click art = mute · hover seek bar = time preview
//   click the right-hand time = toggle total / remaining · long titles scroll (marquee)
//   double-click the title = copy "Artist — Title" (needs wl-copy)
//   keys: space play/pause · ←/→ prev/next · ↑/↓ volume · M mute · , / . seek ∓10s · esc close

Scope {
    id: root

    // ── Hand-off with the other panels (PanelSwitcher + MorphReveal) ──
    // Opening this panel while another is open morphs that one into this one.
    onOpenedChanged: opened ? PanelSwitcher.open("music") : PanelSwitcher.close("music")
    Connections {
        target: PanelSwitcher
        function onActiveChanged() { if (PanelSwitcher.active !== "music" && root.opened) root.close() }
    }

    // Placement works like ClockDrawer: the bar position is read from Waybar's own config,
    // and the panel grows out of that screen edge, tucked into the LEFT side.
    property string waybarConfigPath: Quickshell.env("HOME") + "/.config/waybar/config.jsonc"
    property string barPosition: "top"     // "top" or "bottom" (left/right fall back to top)
    readonly property bool barAtBottom: barPosition === "bottom"
    property int barEdgeOffset: 72         // distance from the screen edge (bar height + margin + gap), same as ClockDrawer
    property int sideMargin: 16            // distance from the left screen edge

    // Pulls "position" out of Waybar's JSONC config, ignoring whole-line // comments.
    function parseBarPosition(text) {
        const clean = String(text || "").split("\n").filter(l => !/^\s*\/\//.test(l)).join("\n")
        const m = clean.match(/"position"\s*:\s*"(top|bottom|left|right)"/)
        barPosition = (m && m[1] === "bottom") ? "bottom" : "top"
    }

    FileView {
        id: waybarConfigFile
        path: root.waybarConfigPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parseBarPosition(text())
    }

    property bool opened: false
    property bool windowVisible: false

    property string title: "Nothing playing"
    property string artist: "Open your music player"
    property string album: ""
    property string player: ""
    property string artUrl: ""
    property string status: "Stopped"
    property real position: 0
    property real duration: 0
    property bool seeking: false
    property double lastSeekAt: 0
    property real trackReveal: 1
    property bool showRemaining: false

    property real volume: 0.7
    property real preMute: 0.7
    readonly property bool muted: volume < 0.005
    property bool shuffle: false
    property string loopMode: "None"
    // when we last changed something, so a slow poll can't undo it on screen
    property double lastVolAt: 0
    property double lastModeAt: 0

    // easter-egg state
    property bool disco: false
    property bool neko: false
    property int artTapCount: 0
    property real discoHue: 0
    property string typed: ""
    property int elevenCount: 0
    property real burst: 1
    property string burstGlyph: "♥"

    // little status pill
    property string toastMsg: ""
    property bool toastOn: false

    readonly property bool playing: status === "Playing"
    readonly property color accent: disco ? Qt.hsla(discoHue, 0.75, 0.6, 1) : Colors.wallAccent

    property real reveal: opened ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.opened ? 440 : 220
            easing.type: Easing.BezierSpline; easing.bezierCurve: root.opened ? Motion.decel : Motion.accel
        }
    }

    function open() {
        closeTimer.stop()
        windowVisible = true
        opened = true
        poll.running = true
        volPoll.running = true
        Qt.callLater(() => keyScope.forceActiveFocus())   // shortcuts work straight away
    }

    function close() {
        opened = false
        disco = false
        closeTimer.restart()
    }

    function toggle() {
        if (opened) close()
        else open()
    }

    function clock(seconds) {
        const v = Math.max(0, Math.floor(Number(seconds) || 0))
        return Math.floor(v / 60) + ":" + String(v % 60).padStart(2, "0")
    }

    function say(msg) {
        toastMsg = msg
        toastOn = true
        toastTimer.restart()
    }

    function celebrate(glyph) {
        burstGlyph = glyph
        burstAnim.restart()
    }

    function idleLine() {
        const h = new Date().getHours()
        if (h < 5) return "Still up? 🌙 Open a music player"
        if (h < 12) return "Good morning ☀ Open a music player"
        if (h < 18) return "Good afternoon ✦ Open a music player"
        return "Good evening 🌆 Open a music player"
    }

    function titleEgg(t) {
        const eggs = [
            ["never gonna give you up", "You just got rolled 🎤"],
            ["happy birthday", "🎂 make a wish!"],
            ["africa", "🌍 Toto approves"],
            ["baby shark", "🦈 there is no escape now"],
            ["bohemian", "🎸 mamma mia, great pick"],
            ["thunderstruck", "⚡ turn it up"]
        ]
        for (let i = 0; i < eggs.length; i++) {
            if (t.indexOf(eggs[i][0]) >= 0) {
                say(eggs[i][1])
                celebrate("♪")
                return
            }
        }
    }

    function applyState(newTitle, newArtist, newArt, length, newStatus, pos, newAlbum, newPlayer) {
        const t = newTitle.length ? newTitle : "Nothing playing"
        if (t !== title) {
            position = 0
            trackAnim.restart()
            if (newTitle.length) titleEgg(t.toLowerCase())
        }
        title = t
        artist = newTitle.length ? newArtist : idleLine()
        album = newTitle.length ? newAlbum : ""
        player = newTitle.length ? newPlayer : ""
        artUrl = newArt
        duration = length
        status = newStatus
        const fresh = Date.now() - lastSeekAt > 700
        if (!seeking && fresh && (Math.abs(pos - position) > 0.3 || newStatus !== "Playing"))
            position = pos
    }

    function commitSeek() {
        if (duration <= 0) return
        lastSeekAt = Date.now()
        Quickshell.execDetached(["playerctl", "position", String(Math.max(0, Math.min(duration, position)))])
    }

    function skipBy(seconds) {
        if (duration <= 0) return
        position = Math.max(0, Math.min(duration, position + seconds))
        commitSeek()
        say(seconds > 0 ? "⏩ +" + seconds + "s" : "⏪ " + seconds + "s")
    }

    function setVolume(v) {
        volume = Math.max(0, Math.min(1, v))
        lastVolAt = Date.now()
        Quickshell.execDetached(["playerctl", "volume", volume.toFixed(3)])
    }

    function nudgeVolume(delta) {
        if (delta > 0 && volume >= 0.999) {
            elevenCount += 1
            if (elevenCount >= 3) {
                elevenCount = 0
                say("This one goes to 11 🎸")
                return
            }
        } else {
            elevenCount = 0
        }
        setVolume(volume + delta)
        const n = Math.round(volume * 10)
        say("♪ " + "▰".repeat(n) + "▱".repeat(10 - n) + "  " + Math.round(volume * 100) + "%")
    }

    function toggleMute() {
        if (muted) {
            setVolume(preMute > 0.02 ? preMute : 0.5)
            say("🔊 and we're back")
        } else {
            preMute = volume
            setVolume(0)
            say("🔇 shh…")
        }
    }

    function togglePlay() {
        Quickshell.execDetached(["playerctl", "play-pause"])
        status = playing ? "Paused" : "Playing"
        pollSoon.restart()
    }

    function toggleShuffle() {
        lastModeAt = Date.now()
        Quickshell.execDetached(["playerctl", "shuffle", "Toggle"])
        root.shuffle = !root.shuffle
        say(root.shuffle ? "🔀 shuffle on" : "shuffle off")
        pollSoon.restart()
    }

    function cycleLoop() {
        if (root.loopMode === "None") root.loopMode = "Track"
        else if (root.loopMode === "Track") root.loopMode = "Playlist"
        else root.loopMode = "None"
        lastModeAt = Date.now()
        Quickshell.execDetached(["playerctl", "loop", root.loopMode])
        say(root.loopMode === "Track" ? "🔂 repeat one"
            : root.loopMode === "Playlist" ? "🔁 repeat all" : "repeat off")
        pollSoon.restart()
    }

    function changeTrack(direction) {          // "previous" or "next"
        Quickshell.execDetached(["playerctl", direction])
        pollSoon.restart()
    }

    function copyNowPlaying() {
        if (!player.length) return
        Quickshell.execDetached(["wl-copy", artist + " — " + title])
        say("📋 copied")
    }

    function registerArtTap() {
        artTapCount += 1
        artTapReset.restart()
        if (artTapCount >= 5) {
            artTapCount = 0
            disco = !disco
            say(disco ? "🪩 disco mode" : "disco off")
        }
    }

    function typeKey(ch) {
        typed = (typed + ch.toLowerCase()).slice(-8)
        if (typed.endsWith("disco")) {
            typed = ""
            disco = !disco
            say(disco ? "🪩 disco mode" : "disco off")
        } else if (typed.endsWith("neko")) {
            typed = ""
            neko = !neko
            say(neko ? "にゃー 🐈" : "the cat wandered off")
        } else if (typed.endsWith("love")) {
            typed = ""
            celebrate("♥")
            say("♥ love this one")
        }
    }

    NumberAnimation {
        id: trackAnim
        target: root
        property: "trackReveal"
        from: 0
        to: 1
        duration: 480
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel
    }

    NumberAnimation {
        id: burstAnim
        target: root
        property: "burst"
        from: 0
        to: 1
        duration: 1600
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel
    }

    Timer {
        id: closeTimer
        interval: 260
        onTriggered: root.windowVisible = false
    }

    Timer {
        id: artTapReset
        interval: 900
        onTriggered: root.artTapCount = 0
    }

    Timer {
        id: toastTimer
        interval: 1800
        onTriggered: root.toastOn = false
    }

    FrameAnimation {
        running: root.opened && root.disco
        onTriggered: root.discoHue = (root.discoHue + frameTime * 0.35) % 1
    }

    Process {
        id: poll
        command: ["playerctl", "metadata", "--format",
            ["{{title}}", "{{artist}}", "{{mpris:artUrl}}", "{{mpris:length}}", "{{status}}", "{{position}}",
             "{{album}}", "{{playerName}}"].join("\t")]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = this.text.replace(/\n$/, "")
                if (!raw.length) {
                    root.applyState("", "", "", 0, "Stopped", 0, "", "")
                    return
                }
                const f = raw.split("\t")
                root.applyState(
                    f[0] || "", f[1] || "", f[2] || "",
                    (Number(f[3]) || 0) / 1000000,
                    f[4] || "Stopped",
                    (Number(f[5]) || 0) / 1000000,
                    f[6] || "", f[7] || "")
            }
        }
    }

    Process {
        id: volPoll
        command: ["playerctl", "volume"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const v = Number(this.text.trim())
                if (this.text.trim().length && !isNaN(v) && Date.now() - root.lastVolAt > 700) root.volume = Math.max(0, Math.min(1, v))
            }
        }
    }

    // shuffle and repeat are read from the player, so the buttons show its real state
    Process {
        id: shufflePoll
        command: ["playerctl", "shuffle"]
        stdout: StdioCollector {
            onStreamFinished: if (Date.now() - root.lastModeAt > 700) root.shuffle = this.text.trim() === "On"
        }
    }

    Process {
        id: loopPoll
        command: ["playerctl", "loop"]
        stdout: StdioCollector {
            onStreamFinished: if (Date.now() - root.lastModeAt > 700) root.loopMode = this.text.trim() || "None"
        }
    }

    Timer {
        interval: 1000
        running: root.opened
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!poll.running) poll.running = true
            if (!volPoll.running) volPoll.running = true
            if (!shufflePoll.running) shufflePoll.running = true
            if (!loopPoll.running) loopPoll.running = true
        }
    }

    Timer {
        id: pollSoon
        interval: 350
        onTriggered: if (!poll.running) poll.running = true
    }

    FrameAnimation {
        running: root.opened && root.playing && !root.seeking
        onTriggered: {
            if (root.duration > 0)
                root.position = Math.min(root.duration, root.position + frameTime)
        }
    }

    IpcHandler {
        target: "musicwidget"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
    }

    component IconButton: Item {
        id: btn
        property string glyph: ""
        property string altGlyph: ""
        property bool showAlt: false
        property int size: 20
        property bool lit: false
        property bool filled: false
        property real corner: height / 2
        readonly property color ink: (btn.filled || btn.lit) ? Colors.bg : Colors.fg
        signal clicked()

        width: 44
        height: 44
        scale: area.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutBack; easing.overshoot: Motion.overshoot } }

        G2Rect {
            anchors.fill: parent
            radius: area.pressed ? 12 : btn.corner
            color: (btn.filled || btn.lit) ? root.accent
                : Qt.alpha(Colors.fg, area.containsMouse ? 0.16 : 0.08)
            opacity: (btn.filled && area.containsMouse) ? 0.88 : 1
            Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: Motion.overshoot } }
            Behavior on color { ColorAnimation { duration: 160 } }
        }
        Text {
            anchors.centerIn: parent
            text: btn.glyph
            color: btn.ink
            font.pixelSize: btn.size
            opacity: btn.showAlt ? 0 : 1
            scale: btn.showAlt ? 0.55 : 1
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
        }
        Text {
            anchors.centerIn: parent
            text: btn.altGlyph
            color: btn.ink
            font.pixelSize: btn.size
            opacity: btn.showAlt ? 1 : 0
            scale: btn.showAlt ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    component RoundedImage: Item {
        id: ri
        property alias source: img.source
        property alias status: img.status
        property real radius: Theme.r(16)
        property real glow: 0.3

        MultiEffect {
            x: 0
            y: 12
            width: ri.width
            height: ri.height
            source: img
            blurEnabled: true
            blur: 1.0
            blurMax: 40
            saturation: 0.5
            opacity: img.status === Image.Ready ? ri.glow : 0
            Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
        }

        G2Rect {
            anchors.fill: parent
            radius: ri.radius
            color: Colors.surface2
        }
        G2Rect {
            id: riMask
            anchors.fill: parent
            radius: ri.radius
            visible: false
            layer.enabled: true
        }
        Image {
            id: img
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
            sourceSize: Qt.size(ri.width * 2, ri.height * 2)
        }
        MultiEffect {
            anchors.fill: parent
            source: img
            maskEnabled: true
            maskSource: riMask
            opacity: img.status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
        }
    }

    component SeekBar: Item {
        id: sk
        property real position: 0
        property real duration: 0
        property real hoverX: 0
        property real phase: 0
        readonly property real progress: duration > 0 ? Math.max(0, Math.min(1, position / duration)) : 0
        readonly property bool active: skMouse.containsMouse || skMouse.pressed
        readonly property real headX: progress * width
        // the wave flattens when paused or while you drag
        property real amp: root.playing && !skMouse.pressed ? 3.2 : 0
        Behavior on amp { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
        signal seekStart()
        signal seekTo(real position)
        signal seekEnd(bool commit)

        height: 24

        function wave(end) {
            const mid = height / 2
            let d = ""
            for (let x = 2; x <= end; x += 2)
                d += (d ? " L" : "M") + x + " " + (mid + amp * Math.sin(x / 28 * Math.PI * 2 - phase)).toFixed(2)
            return d || "M0 " + mid
        }

        FrameAnimation {
            running: root.opened && root.playing
            onTriggered: sk.phase = (sk.phase + frameTime * 5) % (Math.PI * 2)
        }

        Shape {                                  // played part
            anchors.fill: parent
            visible: sk.headX > 8
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: root.accent
                strokeWidth: 4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: sk.wave(sk.headX - 6) }
            }
        }
        G2Rect {                                 // what is left
            x: Math.min(sk.width, sk.headX + 8)
            anchors.verticalCenter: parent.verticalCenter
            width: sk.width - x
            height: 4
            radius: Theme.r(2)
            color: Qt.alpha(Colors.fg, 0.16)
        }
        G2Rect {                                 // handle
            visible: !root.neko
            width: 4
            height: sk.active ? 22 : 16
            radius: Theme.r(2)
            x: Math.max(0, Math.min(parent.width - width, sk.headX - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            color: root.accent
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: Motion.overshoot } }
        }
        Text {
            visible: root.neko
            text: "🐈"
            font.pixelSize: 16
            x: Math.max(0, Math.min(parent.width - implicitWidth, sk.progress * parent.width - implicitWidth / 2))
            anchors.verticalCenter: parent.verticalCenter
        }

        G2Rect {
            width: bubbleText.implicitWidth + 14
            height: 20
            radius: Theme.r(10)
            color: Qt.alpha(Colors.surface2, 0.95)
            border.width: 1
            border.color: Qt.alpha(root.accent, 0.35)
            x: Math.max(0, Math.min(sk.width - width, sk.hoverX - width / 2))
            y: -26
            opacity: (skMouse.containsMouse && sk.duration > 0) ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
            Text {
                id: bubbleText
                anchors.centerIn: parent
                text: root.clock(skMouse.at(sk.hoverX))
                color: Colors.fg
                font.family: Appearance.font
                font.pixelSize: 10
            }
        }

        MouseArea {
            id: skMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: sk.duration > 0
            cursorShape: Qt.PointingHandCursor
            function at(x) {
                return Math.max(0, Math.min(1, x / width)) * sk.duration
            }
            onPressed: mouse => { sk.hoverX = mouse.x; sk.seekStart(); sk.seekTo(at(mouse.x)) }
            onPositionChanged: mouse => {
                sk.hoverX = mouse.x
                if (pressed) sk.seekTo(at(mouse.x))
            }
            onReleased: sk.seekEnd(true)
            onCanceled: sk.seekEnd(false)
        }
    }

    component EqBars: Item {
        id: eq
        property bool active: false
        property color barColor: Colors.wallAccent
        width: 22
        height: 14
        Row {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            Repeater {
                model: 5
                G2Rect {
                    required property int index
                    width: 3
                    radius: Theme.r(1.5)
                    color: eq.barColor
                    opacity: eq.active ? 0.95 : 0.35
                    property real phase: index * 0.7
                    height: eq.active
                        ? 4 + 10 * (0.5 + 0.5 * Math.sin(eqClock.t * (3.2 + index * 0.55) + phase))
                        : 3
                    anchors.bottom: parent.bottom
                }
            }
        }
        FrameAnimation {
            id: eqClock
            property real t: 0
            running: eq.active && root.opened
            onTriggered: t += frameTime
        }
    }

    PanelWindow {
        id: panel
        screen: ShellState.focusedScreen

        // Fullscreen + input mask: the card can morph to/from anywhere on screen,
        // while clicks outside it still reach the windows below.
        anchors { top: true; bottom: true; left: true; right: true }
        mask: Region { item: root.opened ? cardSlot : null }
        visible: root.opened || morph.t > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell:musicwidget"
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // Where the card sits: top-left (or bottom-left), just below (or above) the bar.
        Item {
            id: cardSlot
            x: root.sideMargin
            y: root.barAtBottom ? parent.height - root.barEdgeOffset - height : root.barEdgeOffset
            width: 420
            height: 282
        }

        MorphReveal {
            id: morph
            anchors.fill: parent
            name: "music"
            shown: root.opened
            originItem: cardSlot
            screenName: panel.screen ? panel.screen.name : ""
            // Plain open: grows out of the bar from the corner nearest it.
            openPivot: Qt.point(0, root.barAtBottom ? 1 : 0)
            openScaleX: 0.72
            openScaleY: 0.5
            openX: -22
            openY: root.barAtBottom ? 14 : -14

        Item {
            id: keyScope
            x: cardSlot.x
            y: cardSlot.y
            width: cardSlot.width
            height: cardSlot.height
            focus: root.opened
            Keys.onPressed: event => {
                switch (event.key) {
                case Qt.Key_Escape:
                    root.close()
                    event.accepted = true
                    return
                case Qt.Key_Space:
                    root.togglePlay()
                    event.accepted = true
                    return
                case Qt.Key_Left:
                    root.changeTrack("previous")
                    event.accepted = true
                    return
                case Qt.Key_Right:
                    root.changeTrack("next")
                    event.accepted = true
                    return
                case Qt.Key_Up:
                    root.nudgeVolume(0.05)
                    event.accepted = true
                    return
                case Qt.Key_Down:
                    root.nudgeVolume(-0.05)
                    event.accepted = true
                    return
                case Qt.Key_M:
                    root.toggleMute()
                    event.accepted = true
                    return
                case Qt.Key_Comma:
                    root.skipBy(-10)
                    event.accepted = true
                    return
                case Qt.Key_Period:
                    root.skipBy(10)
                    event.accepted = true
                    return
                }
                if (event.text.length === 1) root.typeKey(event.text)
            }

            G2Rect {
                id: card
                anchors.fill: parent
                radius: Theme.r(32)
                color: Colors.bg
                clip: true
                opacity: 0.99
                border.width: root.disco ? 2 : 1
                border.color: root.disco ? Qt.alpha(root.accent, 0.9) : Qt.alpha(Colors.fg, 0.08)

                Item {
                    id: backdrop
                    anchors.fill: parent
                    opacity: backdropImg.status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }

                    G2Rect {
                        id: backdropMask
                        anchors.fill: parent
                        radius: card.radius
                        visible: false
                        layer.enabled: true
                    }
                    Image {
                        id: backdropImg
                        anchors.fill: parent
                        source: root.artUrl
                        sourceSize: Qt.size(96, 96)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: false
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: backdropImg
                        autoPaddingEnabled: false
                        blurEnabled: true
                        blur: 1.0
                        blurMax: 48
                        saturation: root.disco ? 1.2 : 0.5
                        brightness: root.disco ? 0.05 : -0.05
                        maskEnabled: true
                        maskSource: backdropMask
                    }
                    G2Rect {
                        anchors.fill: parent
                        radius: card.radius
                        color: root.disco
                            ? Qt.hsla(root.discoHue, 0.55, 0.12, 0.55)
                            : Qt.alpha(Colors.bg, 0.55)
                    }
                }

                G2Rect {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Colors.fill3
                    opacity: 0.06
                }

                G2Rect {
                    anchors.fill: parent
                    radius: card.radius
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.alpha(root.accent, 0.10) }
                        GradientStop { position: 0.55; color: Qt.alpha(root.accent, 0.0) }
                        GradientStop { position: 1.0; color: Qt.alpha(Colors.bg, 0.35) }
                    }
                }

                RoundedImage {
                    id: art
                    x: 20
                    y: 20
                    width: 128
                    height: 128
                    radius: root.disco ? 64 : (root.playing ? 28 : 44)
                    source: root.artUrl
                    glow: root.disco ? 0.8 : (root.playing ? 0.3 + 0.3 * art.breath : 0.15)
                    scale: (0.94 + 0.06 * root.trackReveal)
                        * (1 + 0.012 * art.breath)
                        * (root.disco ? 1 + 0.05 * Math.max(0, Math.sin(discoPulse.t * 7)) : 1)
                    Behavior on radius { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: Motion.overshoot } }

                    property real breath: 0
                    SequentialAnimation {
                        running: root.opened && root.playing
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                        NumberAnimation { target: art; property: "breath"; from: 0; to: 1; duration: 1900; easing.type: Easing.InOutSine }
                        NumberAnimation { target: art; property: "breath"; from: 1; to: 0; duration: 1900; easing.type: Easing.InOutSine }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.disco ? "🕺" : "♪"
                        color: root.accent
                        font.pixelSize: root.disco ? 34 : 38
                        opacity: art.status === Image.Ready ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                    }

                    G2Rect {
                        anchors.fill: parent
                        radius: art.radius
                        color: Qt.alpha("black", 0.5)
                        opacity: root.muted ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                        Text {
                            anchors.centerIn: parent
                            text: "🔇"
                            font.pixelSize: 26
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) root.toggleMute()
                            else root.registerArtTap()
                        }
                        onWheel: function(w) {
                            root.nudgeVolume(w.angleDelta.y > 0 ? 0.04 : -0.04)
                        }
                    }
                }

                G2Rect {
                    x: 164
                    y: 124
                    height: 24
                    width: Math.min(236, toastLabel.implicitWidth + 22)
                    radius: Theme.r(12)
                    color: Qt.alpha(Colors.surface2, 0.8)
                    border.width: 1
                    border.color: Qt.alpha(root.accent, 0.35)
                    opacity: root.toastOn ? 1 : 0
                    scale: root.toastOn ? 1 : 0.9
                    transformOrigin: Item.Left
                    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: Motion.overshoot } }
                    Text {
                        id: toastLabel
                        anchors.centerIn: parent
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        text: root.toastMsg
                        color: Colors.fg
                        font.family: Appearance.font
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }

                Column {
                    x: 164
                    y: 24
                    width: parent.width - 164 - 52
                    spacing: 5
                    opacity: root.trackReveal
                    transform: Translate { x: (1 - root.trackReveal) * 14 }

                    Row {
                        spacing: 6
                        height: 16
                        EqBars {
                            active: root.playing
                            barColor: root.accent
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.status.toUpperCase()
                                + (root.player.length ? "  ·  " + root.player.split(".")[0].toUpperCase() : "")
                                + (new Date().getHours() < 5 && root.playing ? "  🌙" : "")
                            color: root.accent
                            font.family: Appearance.font
                            font.pixelSize: 9
                            font.letterSpacing: 1.2
                            font.weight: Font.DemiBold
                        }
                        Text {
                            visible: root.disco
                            text: "·  DISCO"
                            color: Qt.hsla((root.discoHue + 0.5) % 1, 0.85, 0.65, 1)
                            font.family: Appearance.font
                            font.pixelSize: 9
                            font.letterSpacing: 1.2
                            font.weight: Font.DemiBold
                        }
                    }

                    Item {
                        id: titleBox
                        width: parent.width
                        height: titleText.implicitHeight
                        clip: true
                        property real scrollT: 0
                        readonly property real overflow: Math.max(0, titleText.implicitWidth - width)
                        onOverflowChanged: if (overflow <= 0) scrollT = 0

                        Text {
                            id: titleText
                            x: -titleBox.scrollT * titleBox.overflow
                            text: root.title
                            color: root.disco ? Qt.hsla(root.discoHue, 0.7, 0.75, 1) : Colors.fg
                            font.family: Appearance.font
                            font.pixelSize: 20
                            font.weight: Font.Bold
                        }
                        SequentialAnimation {
                            running: titleBox.overflow > 0 && root.opened
                            loops: Animation.Infinite
                            PauseAnimation { duration: 1600 }
                            NumberAnimation {
                                target: titleBox
                                property: "scrollT"
                                from: 0
                                to: 1
                                duration: Math.max(1500, titleBox.overflow * 28)
                                easing.type: Easing.InOutSine
                            }
                            PauseAnimation { duration: 1400 }
                            NumberAnimation {
                                target: titleBox
                                property: "scrollT"
                                to: 0
                                duration: 500
                                easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onDoubleClicked: root.copyNowPlaying()
                        }
                    }
                    Text {
                        width: parent.width
                        text: root.artist
                        color: Colors.label2
                        font.family: Appearance.font
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: root.album.length > 0
                        width: parent.width
                        text: root.album
                        color: Qt.alpha(Colors.label2, 0.65)
                        font.family: Appearance.font
                        font.pixelSize: 11
                        font.italic: true
                        elide: Text.ElideRight
                    }
                }

                Text {
                    x: parent.width - 38
                    y: 18
                    text: "×"
                    color: closeArea.containsMouse ? Colors.fg : Colors.label2
                    font.pixelSize: 22
                    rotation: closeArea.containsMouse ? 90 : 0
                    scale: closeArea.pressed ? 0.8 : 1
                    Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: Motion.overshoot } }
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                    Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        anchors.margins: -8
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }

                SeekBar {
                    x: 20
                    y: 162
                    width: parent.width - 40
                    position: root.position
                    duration: root.duration
                    onSeekStart: root.seeking = true
                    onSeekTo: p => root.position = p
                    onSeekEnd: commit => {
                        root.seeking = false
                        if (commit) root.commitSeek()
                    }
                }

                Item {
                    x: 20
                    y: 190
                    width: parent.width - 40
                    height: 14
                    Text {
                        anchors.left: parent.left
                        text: root.clock(root.position)
                        color: Colors.label2
                        font.family: Appearance.font
                        font.pixelSize: 10
                    }
                    Text {
                        id: totalLabel
                        anchors.right: parent.right
                        text: root.showRemaining
                            ? "-" + root.clock(root.duration - root.position)
                            : root.clock(root.duration)
                        color: totalArea.containsMouse ? Colors.fg : Colors.label2
                        font.family: Appearance.font
                        font.pixelSize: 10
                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }
                        MouseArea {
                            id: totalArea
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showRemaining = !root.showRemaining
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 212
                    height: 52
                    spacing: 10

                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: "󰒝"
                        size: 18
                        lit: root.shuffle
                        corner: root.shuffle ? 14 : height / 2
                        onClicked: root.toggleShuffle()
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        height: 48
                        glyph: "󰒮"
                        size: 22
                        onClicked: root.changeTrack("previous")
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 96
                        height: 52
                        glyph: "󰐊"
                        altGlyph: "󰏤"
                        showAlt: root.playing
                        filled: true
                        corner: root.playing ? 16 : height / 2
                        size: 26
                        onClicked: root.togglePlay()
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        height: 48
                        glyph: "󰒭"
                        size: 22
                        onClicked: root.changeTrack("next")
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: root.loopMode === "Track" ? "󰑘" : "󰑖"
                        size: 18
                        lit: root.loopMode !== "None"
                        corner: lit ? 14 : height / 2
                        onClicked: root.cycleLoop()
                    }
                }

                Repeater {
                    model: root.burst < 1 ? 9 : 0
                    Text {
                        required property int index
                        text: root.burstGlyph
                        color: Qt.hsla((0.92 + index * 0.04) % 1, 0.75, 0.7, 1)
                        font.pixelSize: 14 + (index % 3) * 4
                        x: 30 + (index * 43) % Math.max(40, card.width - 60)
                        y: card.height - 40 - root.burst * (90 + (index % 4) * 30)
                        rotation: Math.sin(index + root.burst * 6) * 18
                        opacity: Math.sin(Math.PI * root.burst)
                    }
                }

                Repeater {
                    model: root.disco ? 12 : 0
                    G2Rect {
                        required property int index
                        width: 4 + (index % 3)
                        height: width
                        radius: width / 2
                        color: Qt.hsla((root.discoHue + index * 0.08) % 1, 0.85, 0.6, 0.85)
                        x: 20 + (index * 31) % Math.max(40, card.width - 40)
                        y: 20 + ((index * 47) % Math.max(40, card.height - 40))
                        opacity: 0.35 + 0.4 * Math.sin(discoPulse.t * 2 + index)
                    }
                }
                FrameAnimation {
                    id: discoPulse
                    property real t: 0
                    running: root.disco && root.opened
                    onTriggered: t += frameTime
                }
            }
        }
        }
    }
}
