import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    property string from: ""
    property string to: ""
    property int mode: 0
    property bool active: false
    property string wallpaperSetter: ""

    function detectSetter() {
        // Prefer explicit setter, then common wallpaper engines.
        // Keep this optional: transition can still play even if final apply command is unavailable.
        return "bash -lc 'for c in awww swww; do command -v \"$c\" >/dev/null 2>&1 && { echo \"$c\"; exit 0; }; done; exit 0'"
    }

    IpcHandler {
        target: "walltrans"
        function run(from: string, to: string): void {
            root.active = false
            root.from = from || ""
            root.to = to || ""
            root.mode = Math.floor(Math.random() * 3)
            if (!root.to) return
            detectProc.command = ["bash", "-lc", "for c in awww swww; do command -v \"$c\" >/dev/null 2>&1 && { echo \"$c\"; exit 0; }; done; exit 0"]
            detectProc.running = true
        }
    }

    Process {
        id: detectProc
        running: false
        stdout: SplitParser {
            onRead: data => {
                const t = (data || "").trim()
                if (t) root.wallpaperSetter = t
            }
        }
        onExited: {
            root.active = true
        }
    }

    LazyLoader {
        active: root.active
        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            color: "transparent"

            Image { id: a; anchors.fill: parent; source: root.from ? "file://" + root.from : ""; fillMode: Image.PreserveAspectCrop; layer.enabled: true; visible: false }
            Image { id: b; anchors.fill: parent; source: root.to ? "file://" + root.to : ""; fillMode: Image.PreserveAspectCrop; layer.enabled: true; visible: false }

            ShaderEffect {
                anchors.fill: parent
                property var fromTex: a
                property var toTex: b
                property real progress: 0
                property real mode: root.mode
                property real aspect: width / Math.max(1, height)
                fragmentShader: Qt.resolvedUrl("wall.frag.qsb")
                NumberAnimation on progress {
                    from: 0; to: 1; duration: 1400; easing.type: Easing.InOutCubic
                    onFinished: {
                        if (root.wallpaperSetter !== "") setter.running = true
                        done.start()
                    }
                }
            }
            Process {
                id: setter
                command: root.wallpaperSetter === "swww"
                    ? ["swww", "img", root.to, "--transition-type", "none"]
                    : ["awww", "img", root.to, "--transition-type", "none"]
            }
            Timer { id: done; interval: root.wallpaperSetter === "" ? 0 : 400; onTriggered: root.active = false }
        }
    }
}
