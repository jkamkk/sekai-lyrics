import QtQuick
import qs.modules.common

// Standalone replacement for SekaiPop's Edit Desktop chrome: no edit mode,
// just a resize grip in the card's bottom-right corner (shown on hover) and
// the same interface LyricsWidget talks to. Dragging the card itself is the
// widget's own dragArea; position/size persist through LyricsService.
Item {
    id: root
    property string widgetId: ""
    property Item target: null
    property real roomW: 0
    property real roomH: 0
    property string screenName: ""
    property bool resizable: false
    property real minW: 240
    property real minH: 120
    property real maxW: 2400
    property real maxH: 900
    property bool ownDrag: false
    readonly property bool selected: false
    readonly property bool dragging: grip.pressed
    readonly property bool raised: grip.pressed || root.ownDrag
    signal resized(real w, real h)
    signal moved
    signal removeRequested

    anchors.fill: parent
    z: 50

    Rectangle {
        id: handle
        width: 18; height: 18; radius: 5
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        color: Theme.accentCyan
        opacity: grip.containsMouse || grip.pressed ? 0.85 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
    MouseArea {
        id: grip
        anchors.fill: handle
        anchors.margins: -8
        hoverEnabled: true
        enabled: root.resizable && root.target !== null
        cursorShape: Qt.SizeFDiagCursor
        property real startX: 0
        property real startW: 0
        onPressed: mouse => {
            const p = grip.mapToItem(root.parent, mouse.x, mouse.y)
            grip.startX = p.x
            grip.startW = root.target.width
        }
        onPositionChanged: mouse => {
            if (!grip.pressed) return
            const p = grip.mapToItem(root.parent, mouse.x, mouse.y)
            const w = Math.max(root.minW, Math.min(root.maxW, grip.startW + (p.x - grip.startX)))
            root.resized(w, root.target.height)
        }
        onReleased: root.moved()
    }
}
