pragma Singleton
import Quickshell

Singleton {
    readonly property bool stageEnabled: true
    readonly property string panel: ""
    readonly property int bandH: 0
    readonly property var focusedScreen:
        Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
}
