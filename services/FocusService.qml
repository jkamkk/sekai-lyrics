pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Standalone: is any window on this monitor's active workspace?
// The lyrics widget uses it to pick its layer: busy and not pinned on top
// means Bottom (under the windows); an empty desktop means Overlay so the
// title stays clickable above transparent desktop layers.
// Facts come from Quickshell's Hyprland models (the event socket it already
// has); refreshToplevels() fills in mapped/hidden/pinned after the events
// that can change them. No polling, no hyprctl process. On a compositor
// without Hyprland the models stay empty, busyOn reads false, and the
// widget stays on Overlay exactly as before this service existed.
Singleton {
    id: root

    // monitor name -> busy (bool). Replaced only when something changed, so
    // bindings that call busyOn() wake only on a real change.
    property var screens: ({})

    function busyOn(screenName) {
        if (!screenName)
            return false
        return root.screens[screenName] === true
    }

    function isShell(cls) {
        if (typeof cls !== "string" || cls === "")
            return false
        const lower = cls.toLowerCase()
        return lower === "quickshell" || lower === "org.quickshell" || lower === "sekaipop"
    }

    function recompute() {
        const next = {}
        const mons = Hyprland.monitors.values
        const wins = Hyprland.toplevels.values
        for (let m = 0; m < mons.length; m++) {
            const mon = mons[m]
            if (!mon || !mon.name)
                continue
            const aw = mon.activeWorkspace
            const wsId = aw ? aw.id : 0
            const sp = mon.lastIpcObject ? mon.lastIpcObject.specialWorkspace : null
            const specialId = sp && sp.id ? sp.id : 0
            let busy = false
            for (let i = 0; i < wins.length && !busy; i++) {
                const t = wins[i]
                const o = t.lastIpcObject || {}
                if (o.mapped === false || o.hidden === true)
                    continue
                if (root.isShell(typeof o.class === "string" ? o.class : ""))
                    continue
                const ws = t.workspace
                const wid = ws ? ws.id : 0
                if (wsId && wid === wsId)
                    busy = true
                else if (specialId && wid === specialId)
                    busy = true
                else if (o.pinned === true && ws && ws.monitor && ws.monitor.name === mon.name)
                    busy = true
            }
            next[mon.name] = busy
        }
        const oldKeys = Object.keys(root.screens)
        const newKeys = Object.keys(next)
        let same = oldKeys.length === newKeys.length
        if (same) {
            for (let k = 0; k < newKeys.length; k++) {
                if (root.screens[newKeys[k]] !== next[newKeys[k]]) {
                    same = false
                    break
                }
            }
        }
        if (!same)
            root.screens = next
    }

    // One recompute per turn of the event loop, however many signals asked.
    function schedule() { recalcTimer.restart() }

    Timer {
        id: recalcTimer
        interval: 0
        onTriggered: root.recompute()
    }

    // mapped/hidden/pinned only arrive via refreshToplevels(); ask after the
    // events that can change them, debounced (events come in bursts).
    Timer {
        id: refreshTimer
        interval: 30
        onTriggered: {
            Hyprland.refreshToplevels()
            Hyprland.refreshMonitors()
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            switch (event.name) {
            case "openwindow":
            case "closewindow":
            case "movewindowv2":
            case "changefloatingmode":
            case "fullscreen":
            case "pin":
            case "focusedmon":
            case "workspacev2":
            case "moveworkspacev2":
            case "destroyworkspacev2":
            case "monitoraddedv2":
            case "monitorremoved":
            case "activespecialv2":
            case "configreloaded":
                refreshTimer.restart()
                root.schedule()
                break
            default:
                break
            }
        }
    }

    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() { root.schedule() }
    }

    Connections {
        target: Hyprland.monitors
        function onValuesChanged() { root.schedule() }
    }

    Connections {
        target: Hyprland.workspaces
        function onValuesChanged() { root.schedule() }
    }

    Component.onCompleted: {
        root.recompute()
        refreshTimer.restart()
    }
}
