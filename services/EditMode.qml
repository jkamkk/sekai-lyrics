pragma Singleton
import QtQuick
import Quickshell
import qs.services
// No Edit Desktop standalone: layout mode (LyricsService.layoutMode, from
// the lyrics settings) is the only "editing" there is. Dragging is allowed
// only while it is on.
Singleton {
    readonly property bool active: LyricsService.layoutMode
    readonly property bool desktopDragAllowed: LyricsService.layoutMode
    readonly property bool compactWindows: false
    readonly property string screenName: ""
    readonly property string editTarget: ""
    function editing(name) { return LyricsService.layoutMode }
    function removeFrom(id, screen) {}
}
