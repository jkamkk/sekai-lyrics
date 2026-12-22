pragma Singleton
import QtQuick
import Quickshell
// No Edit Desktop standalone: dragging is always allowed, nothing is "editing".
Singleton {
    readonly property bool active: false
    readonly property bool desktopDragAllowed: true
    readonly property bool compactWindows: false
    readonly property string screenName: ""
    readonly property string editTarget: ""
    function editing(name) { return false }
    function removeFrom(id, screen) {}
}
