// MorphReveal.qml — wraps a panel's content and animates it in/out.
//
// • Plain open/close: the panel grows from `openPivot` using the openScale /
//   openX / openY start state (so each panel can keep "grows out of the bar").
// • Hand-off (another panel was open): this panel MORPHS out of the previous
//   panel's rectangle — position, width and height — while the previous one
//   sinks, blurs and fades. Two layer surfaces, read as one shape changing.
//
// Requirements:
//  • The PanelWindow is fullscreen (anchored to all four edges, ExclusionMode
//    Ignore) so window coordinates are screen coordinates and the morph is not
//    clipped by a small window. Use `mask: Region { item: ... }` so clicks
//    outside the card still reach the apps below.
//  • `originItem` is an UNTRANSFORMED slot item that lives outside this
//    component (a sibling), holding the card's real position and size.
import QtQuick
import QtQuick.Effects

Item {
    id: m

    required property string name
    property bool shown: false
    property Item originItem: m
    property point windowOffset: Qt.point(0, 0)
    property string screenName: ""
    property bool blurOnHandoff: true

    // Plain open/close (no other panel involved).
    // Pivot is a fraction of originItem: (0,0) top-left … (1,1) bottom-right.
    property real openScaleX: 0.94
    property real openScaleY: 0.94
    property real openX: 0
    property real openY: 14
    property point openPivot: Qt.point(0.5, 0.5)
    property int openDuration: Motion.panelOpenMs
    property int closeDuration: Motion.panelCloseMs

    default property alias content: visual.data

    // 0 = hidden, 1 = fully open. Bind window visibility to `shown || t > 0`.
    property real t: 0
    readonly property bool busy: animIn.running || animOut.running
    property bool entering: false
    property bool handoff: false

    // State at t = 0.
    property real fromSX: 1
    property real fromSY: 1
    property real fromX: 0
    property real fromY: 0
    property real pivotX: width / 2
    property real pivotY: height / 2

    signal opened()
    signal closed()

    function publish() {
        if (!originItem || originItem.width <= 0) return
        const p = originItem.mapToItem(null, 0, 0)
        PanelSwitcher.register(name, {
            x: p.x + windowOffset.x, y: p.y + windowOffset.y,
            w: originItem.width, h: originItem.height,
            screen: screenName
        })
    }

    function _plain(ref, rw, rh) {
        pivotX = ref.x + rw * openPivot.x
        pivotY = ref.y + rh * openPivot.y
        fromSX = openScaleX
        fromSY = openScaleY
        fromX = openX
        fromY = openY
    }

    function _start() {
        const ref = originItem.mapToItem(m, 0, 0)
        const rw = Math.max(1, originItem.width), rh = Math.max(1, originItem.height)

        if (shown) {
            entering = true
            const prev = PanelSwitcher.previous
            const o = prev !== "" && prev !== name ? PanelSwitcher.originFor(prev) : null
            handoff = !!o && o.w > 0 && (!o.screen || !screenName || o.screen === screenName)
            if (handoff) {
                // Start exactly on top of the previous panel's rectangle.
                pivotX = ref.x + rw / 2
                pivotY = ref.y + rh / 2
                const local = m.mapFromItem(null, o.x - windowOffset.x, o.y - windowOffset.y)
                fromSX = Math.max(0.1, Math.min(2.5, o.w / rw))
                fromSY = Math.max(0.1, Math.min(2.5, o.h / rh))
                fromX = local.x + o.w / 2 - pivotX
                fromY = local.y + o.h / 2 - pivotY
            } else {
                _plain(ref, rw, rh)
            }
            animOut.stop()
            animIn.duration = handoff ? Motion.handoffOpenMs : openDuration
            animIn.restart()
        } else {
            entering = false
            handoff = PanelSwitcher.active !== "" && PanelSwitcher.active !== name
            if (handoff) {
                pivotX = ref.x + rw / 2
                pivotY = ref.y + rh / 2
                fromSX = 0.9; fromSY = 0.9; fromX = 0; fromY = 0
            } else {
                _plain(ref, rw, rh)
            }
            animIn.stop()
            animOut.duration = handoff ? Motion.handoffCloseMs : closeDuration
            animOut.restart()
        }
    }

    // Deferred one tick: the window has its real size and the switcher has
    // finished updating `previous` / `active` by then.
    onShownChanged: Qt.callLater(m._start)

    Connections {
        target: PanelSwitcher
        function onAboutToSwitch(from, to) { if (from === m.name && m.shown) m.publish() }
    }

    // Emphasized decelerate: arrives quickly, settles softly.
    NumberAnimation {
        id: animIn
        target: m; property: "t"; to: 1
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.panelDecel
        onFinished: { m.publish(); m.opened() }
    }
    // Emphasized accelerate: leaves quickly, no braking.
    NumberAnimation {
        id: animOut
        target: m; property: "t"; to: 0
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.panelAccel
        onFinished: m.closed()
    }

    Item {
        id: visual
        anchors.fill: parent
        visible: m.t > 0
        opacity: m.entering ? Math.min(1, m.t * 1.7) : m.t
        transform: [
            Scale {
                origin.x: m.pivotX; origin.y: m.pivotY
                xScale: m.fromSX + (1 - m.fromSX) * m.t
                yScale: m.fromSY + (1 - m.fromSY) * m.t
            },
            Translate { x: m.fromX * (1 - m.t); y: m.fromY * (1 - m.t) }
        ]
        layer.enabled: m.blurOnHandoff && m.handoff && !m.entering && m.busy
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 40
            blur: Math.min(1, (1 - m.t) * 1.4)
        }
    }
}
