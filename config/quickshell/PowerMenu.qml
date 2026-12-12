import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "."

Scope {
    id: root

    property bool opened: false
    property bool windowVisible: false
    property string armed: ""
    property int selected: 0
    property real armLeft: 0

    property int battery: -1
    property bool charging: false
    readonly property bool batteryCritical: battery >= 0 && battery <= 15 && !charging

    readonly property var actions: [
        { id: "lock", label: "Lock", glyph: "󰌾", verb: "lock", confirm: false },
        { id: "sleep", label: "Sleep", glyph: "󰒲", verb: "suspend", confirm: false },
        { id: "restart", label: "Restart", glyph: "󰜉", verb: "reboot", confirm: true },
        { id: "shutdown", label: "Shut down", glyph: "󰐥", verb: "poweroff", confirm: true }
    ]

    property real reveal: opened ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.opened ? 380 : 200
            easing.type: Easing.BezierSpline; easing.bezierCurve: root.opened ? Motion.decel : Motion.accel
        }
    }

    function open() {
        closeTimer.stop()
        armed = ""
        selected = 0
        windowVisible = true
        opened = true
        batQuery.running = true
    }

    function close() {
        opened = false
        armed = ""
        armTimer.stop()
        armAnim.stop()
        armLeft = 0
        closeTimer.restart()
    }

    function toggle() { if (opened) close(); else open() }

    function run(i) {
        const action = actions[i]
        if (action.confirm && armed !== action.id) {
            armed = action.id
            armTimer.restart()
            armAnim.restart()
            return
        }
        close()
        // Lock uses the shell's own lock screen; if that is not loaded, logind -> hypridle -> lock_cmd takes over.
        const cmd = action.id === "lock" ? "qs ipc call lock lock || loginctl lock-session" : "systemctl " + action.verb
        Quickshell.execDetached(["sh", "-c", "sleep 0.35; " + cmd])
    }

    function batGlyph() {
        if (charging) return "󰂄"
        if (battery < 0) return "󰂑"
        if (battery <= 15) return "󰂃"
        if (battery <= 30) return "󰁻"
        if (battery <= 50) return "󰁽"
        if (battery <= 80) return "󰂀"
        return "󰁹"
    }

    Timer { id: closeTimer; interval: 260; onTriggered: root.windowVisible = false }
    Timer { id: armTimer; interval: 3000; onTriggered: root.armed = "" }
    NumberAnimation { id: armAnim; target: root; property: "armLeft"; from: 1; to: 0; duration: 3000; easing.type: Easing.Linear }

    Process {
        id: batQuery
        command: ["sh", "-c",
            'cap=""; st=""; '
            + 'for d in /sys/class/power_supply/BAT* /sys/class/power_supply/bat*; do '
            + '  [ -f "$d/capacity" ] || continue; '
            + '  cap=$(cat "$d/capacity" 2>/dev/null); '
            + '  st=$(cat "$d/status" 2>/dev/null); break; '
            + 'done; echo "${cap:-}"; echo "${st:-}"']
        running: false
        stdout: StdioCollector { id: batOut }
        onExited: {
            const lines = batOut.text.trim().split("\n")
            const cap = parseInt(lines[0])
            root.battery = isNaN(cap) ? -1 : Math.max(0, Math.min(100, cap))
            const st = (lines[1] || "").trim().toLowerCase()
            root.charging = st.indexOf("charg") >= 0 && st.indexOf("discharg") < 0
        }
    }
    Timer {
        interval: 4000
        running: root.opened
        repeat: true
        onTriggered: if (!batQuery.running) batQuery.running = true
    }

    IpcHandler {
        target: "powermenu"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
    }

    PanelWindow {
        id: panel
        screen: ShellState.focusedScreen
        anchors { top: true; bottom: true; left: true; right: true }
        visible: root.windowVisible
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell:powermenu"
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Item {
            id: stage
            anchors.fill: parent
            focus: root.opened

            Keys.onEscapePressed: root.close()
            Keys.onLeftPressed: root.selected = (root.selected + root.actions.length - 1) % root.actions.length
            Keys.onRightPressed: root.selected = (root.selected + 1) % root.actions.length
            Keys.onTabPressed: root.selected = (root.selected + 1) % root.actions.length
            Keys.onReturnPressed: root.run(root.selected)
            Keys.onEnterPressed: root.run(root.selected)
            Keys.onSpacePressed: root.run(root.selected)
            Keys.onPressed: event => {
                if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + root.actions.length) {
                    root.selected = event.key - Qt.Key_1
                    root.run(root.selected)
                    event.accepted = true
                }
            }

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: 0.5 * root.reveal
            }
            MouseArea { anchors.fill: parent; onClicked: root.close() }

            G2Rect {
                id: card
                anchors.centerIn: parent
                width: root.actions.length * 132 + (root.actions.length - 1) * 14 + 2 * 28
                height: 248
                radius: M3.cornerXL
                color: M3.surfaceContainer
                opacity: Math.min(1, root.reveal * 1.8) * 0.99
                scale: 0.85 + 0.15 * root.reveal

                MouseArea { anchors.fill: parent }

                Text {
                    x: 28; y: 20
                    text: "POWER"
                    color: Colors.label2
                    font.family: Appearance.font
                    font.pixelSize: 11
                    font.letterSpacing: 1.5
                }

                // battery chip (kept)
                G2Rect {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 16
                    height: 26
                    width: batRow.implicitWidth + 18
                    radius: Theme.r(13)
                    color: root.batteryCritical ? "#e5484d"
                        : (root.charging ? Qt.alpha(Colors.wallAccent, 0.2) : Colors.surface2)
                    visible: root.battery >= 0
                    Row {
                        id: batRow
                        anchors.centerIn: parent
                        spacing: 7
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.batGlyph()
                            color: root.batteryCritical ? "#fff" : (root.charging ? Colors.wallAccent : Colors.fg)
                            font.pixelSize: 13
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.battery + "%" + (root.charging ? " · charging" : (root.batteryCritical ? " · critical" : ""))
                            color: root.batteryCritical ? "#fff" : Colors.fg
                            font.family: Appearance.font
                            font.pixelSize: 11
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    y: 14
                    text: "×"
                    color: closeArea.containsMouse ? Colors.fg : Colors.label2
                    font.pixelSize: 24
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        anchors.margins: -8
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }

                Row {
                    x: 28
                    y: 56
                    spacing: 14
                    Repeater {
                        model: root.actions
                        delegate: G2Rect {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property bool isArmed: root.armed === modelData.id
                            readonly property bool picked: root.selected === index
                            readonly property color armColor: modelData.id === "shutdown" ? "#e5484d"
                                : (modelData.id === "restart" ? "#f2802a" : Colors.wallAccent)

                            width: 132
                            height: 132
                            radius: area.pressed ? M3.cornerM : (picked || isArmed ? M3.cornerXL : M3.cornerL)
                            color: isArmed ? armColor : (picked ? M3.primaryContainer : M3.surfaceContainerHigh)
                            Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spring } }
                            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.decel } }

                            StateLayer { radius: tile.radius; hovered: area.containsMouse; pressed: area.pressed }

                            Column {
                                anchors.centerIn: parent
                                spacing: 12
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tile.modelData.glyph
                                    color: tile.isArmed ? "#fff" : Colors.wallAccent
                                    font.pixelSize: 42
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: tile.isArmed ? "Click again" : tile.modelData.label
                                    color: tile.isArmed ? "#fff" : Colors.fg
                                    font.family: Appearance.font
                                    font.pixelSize: 12
                                }
                            }

                            G2Rect {
                                x: 18
                                y: parent.height - 14
                                height: 3
                                radius: Theme.r(2)
                                width: (parent.width - 36) * root.armLeft
                                color: "#fff"
                                opacity: tile.isArmed ? 0.85 : 0
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.margins: 12
                                text: tile.index + 1
                                color: tile.isArmed ? "#fff" : Colors.label2
                                opacity: 0.7
                                font.family: Appearance.font
                                font.pixelSize: 10
                            }

                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.selected = tile.index
                                onClicked: root.run(tile.index)
                            }
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - 34
                    text: root.armed.length
                        ? "Click again to confirm  ·  Esc to cancel"
                        : "← → choose  ·  1 2 3 4 quick  ·  Enter select  ·  Esc close"
                    color: Colors.label2
                    font.family: Appearance.font
                    font.pixelSize: 9
                }
            }
        }
    }
}
