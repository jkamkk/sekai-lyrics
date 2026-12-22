pragma Singleton
import QtQuick
import Quickshell
// No per-monitor clones standalone; the one widget keeps its spot in LyricsService.
Singleton {
    readonly property bool loaded: true
    readonly property var screens: ({})
    function spot(id, screen) { return null }
    function setSpot(id, screen, x, y, scale) {}
    function clearSpot(id, screen) {}
    function clearAll(id) {}
}
