import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: root

    property bool locked: false
    property string password: ""
    property int failTick: 0
    property string wallpaper: ""
    property bool unlocking: false

    // qs ipc call lock lock   (same name your power menu, clock drawer and hypridle already use)
    IpcHandler {
        target: "lock"
        function lock(): void { root.locked = true }
    }

    // Colours come straight from your Theme singleton (theme.json + the matugen
    // theme.wallpaper.json), so the lock screen always matches the rest of the shell.
    // The wallpaper path is written by ~/.local/bin/wallpaper-sync.
    FileView {
        path: Quickshell.env("HOME") + "/.cache/wallpaper/path"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.wallpaper = text().trim()
    }

    PamContext {
        id: pam
        onPamMessage: { if (responseRequired) respond(root.password) }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.unlocking = true
                unlockFade.restart()
            } else {
                root.failTick++
            }
            root.password = ""
        }
    }

    // Satisfying unlock transition: fade/scale out, then release the session lock.
    SequentialAnimation {
        id: unlockFade
        NumberAnimation { target: content; property: "opacity"; to: 0; duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.accel }
        ScriptAction { script: { root.locked = false; root.unlocking = false; content.opacity = 1; content.clear(); content.focusInput() } }
    }

    function act(id) {
        switch (id) {
        case "power":  Quickshell.execDetached(["systemctl", "poweroff"]); break
        case "reboot": Quickshell.execDetached(["systemctl", "reboot"]); break
        case "sleep":  Quickshell.execDetached(["systemctl", "suspend"]); break
        case "logout": Quickshell.execDetached(["loginctl", "terminate-user", Quickshell.env("USER")]); break
        }
    }

    WlSessionLock {
        locked: root.locked

        WlSessionLockSurface {
            color: Theme.cBg

            Image {
                anchors.fill: parent
                source: root.wallpaper !== "" ? "file://" + root.wallpaper : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            // Soft themed veil so the cross reads clearly over any wallpaper.
            Rectangle {
                anchors.fill: parent
                color: Theme.alpha(Theme.cBg, 0.28)
            }

            Content {
                id: content
                anchors.fill: parent
                userName: Quickshell.env("USER")
                headerText: "Session locked"
                buttonText: "UNLOCK"
                busy: pam.active || root.unlocking
                ink: Theme.cOnWallAccent
                inkText: Theme.cBg
                glass: Theme.cSurface2
                muted: Theme.cLabel2
                pill: Theme.cFill3
                pillText: Theme.cFg
                fieldColor: Theme.cFill2
                errorColor: Theme.cDanger
                accent: Theme.cNotchColor

                tiles: [
                    { id: "power",  glyph: "⏻", title: "POWER",   sub: "SHUT DOWN", active: false },
                    { id: "logout", glyph: "↪", title: "SESSION", sub: "LOG OUT",   active: true },
                    { id: "reboot", glyph: "↻", title: "REBOOT",  sub: "RESTART",   active: false },
                    { id: "sleep",  glyph: "☾", title: "SLEEP",   sub: "SUSPEND",   active: false }
                ]

                onSubmitted: pw => { root.password = pw; content.clear(); pam.start() }
                onTileClicked: id => root.act(id)
                Component.onCompleted: focusInput()
            }

            Connections {
                target: root
                function onFailTickChanged() { content.shake(); content.focusInput() }
                function onLockedChanged() { if (root.locked) { content.opacity = 1; content.clear(); content.focusInput() } }
            }
        }
    }
}
