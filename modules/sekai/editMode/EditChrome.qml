import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Layout mode's outfit for the card, copied from SekaiPop's Edit Desktop
// chrome: a cyan outline (mint and thicker while gripped), diamonds on
// three corners (the bottom-right one is the resize grip), and a cream
// done badge on the top-left corner that leaves layout mode.
// Draws nothing, and takes no clicks, while layout mode is off; dragging
// is the widget's own dragArea, gated on the same switch (EditMode stub).
// While dragging, the card snaps to the screen centre (each axis on its
// own, within 12 px) and reports its rect for the centre guides.
Item {
    id: root
    readonly property var mt: Theme.of(QsWindow.window)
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
    readonly property bool editing: LyricsService.layoutMode
    readonly property bool selected: root.editing
    readonly property bool dragging: gripArea.pressed
    readonly property bool gripped: root.editing && (root.ownDrag || gripArea.pressed)
    readonly property bool raised: root.gripped
    signal resized(real w, real h)
    signal moved
    signal removeRequested

    anchors.fill: parent
    z: 50

    // On / off is a pop, not a fade (SekaiPop's outfitIn/out).
    property real pop: 0
    visible: root.pop > 0.001
    // Only the chrome moves, and only a little: a big overshoot here reads
    // as the card itself swelling.
    opacity: Math.max(0, Math.min(1, root.pop))
    scale: 0.97 + 0.03 * Math.max(0, Math.min(1, root.pop))
    transformOrigin: Item.Center
    onEditingChanged: {
        if (root.editing) { outfitOut.stop(); outfitIn.restart(); root.report() }
        else { outfitIn.stop(); outfitOut.restart() }
    }
    Component.onCompleted: root.pop = root.editing ? 1 : 0
    NumberAnimation { id: outfitIn; target: root; property: "pop"; to: 1
        duration: 320; easing.type: Easing.OutCubic }
    NumberAnimation { id: outfitOut; target: root; property: "pop"; to: 0
        duration: 280; easing.type: Easing.InCubic }

    function report() {
        const t = root.target
        if (t && root.editing)
            LyricsService.reportLayoutCard(t.x, t.y, t.width, t.height, root.screenName)
    }
    // Centre snap, per axis, while the card is being dragged.
    property bool snapping: false
    function snapCard() {
        const t = root.target
        if (!t || root.snapping || !root.editing)
            return
        if (root.ownDrag) {
            root.snapping = true
            const cx = (root.roomW - t.width) / 2
            const cy = (root.roomH - t.height) / 2
            if (Math.abs(t.x - cx) <= 12) t.x = cx
            if (Math.abs(t.y - cy) <= 12) t.y = cy
            root.snapping = false
        }
        root.report()
    }
    Connections {
        target: root.target
        function onXChanged() { root.snapCard() }
        function onYChanged() { root.snapCard() }
        function onWidthChanged() { root.report() }
        function onHeightChanged() { root.report() }
    }

    // ===== outline =====
    Rectangle {
        anchors.fill: parent
        anchors.margins: -12
        radius: root.mt.radiusOuter + 12
        color: "transparent"
        border.width: 6
        border.color: root.mt.accentMint
        opacity: root.gripped ? 0.34 : 0.28
        antialiasing: true
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -6
        radius: root.mt.radiusOuter + 6
        color: "transparent"
        border.width: root.gripped ? 4 : 3
        border.color: root.gripped ? root.mt.accentMint : root.mt.accentCyan
        antialiasing: true
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }

    // ===== corner notes =====
    Repeater {
        model: 4
        Rectangle {
            required property int index
            readonly property bool atRight: index === 1 || index === 3
            readonly property bool atBottom: index === 2 || index === 3
            readonly property bool grip: root.resizable && index === 3
            visible: index !== 0
            width: grip ? 20 : 13
            height: grip ? 20 : 13
            radius: 3
            rotation: 45
            color: grip ? root.mt.accentMint : root.mt.accentCyan
            border.width: 2
            border.color: root.mt.colBorder
            antialiasing: true
            x: (atRight ? root.width + 6 : -6) - width / 2
            y: (atBottom ? root.height + 6 : -6) - height / 2
            scale: root.gripped ? 1.35 : 1
            Behavior on scale {
                NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
            }
            // The grip carries a resize icon so it reads as the draggable
            // one. Counter-rotated: the diamond itself sits at 45 degrees.
            MaterialIcon {
                visible: grip
                anchors.centerIn: parent
                rotation: -45
                name: "open_in_full"
                size: 13
                fill: 1
                color: "#ffffff"
            }
        }
    }

    // Top-left done badge: click leaves layout mode.
    Rectangle {
        id: minusBadge
        width: 28; height: 28; radius: 14
        x: -6 - width / 2
        y: -6 - height / 2
        color: minusArea.containsMouse ? Qt.rgba(1,1,1,0.5) : Qt.rgba(1,1,1,0.35)
        border.width: 1
        border.color: root.mt.colBorder
        antialiasing: true
        scale: root.gripped ? 1.15 : 1
        Behavior on scale {
            NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
        }
        Canvas {
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.strokeStyle = "#2b2f36"
                ctx.lineWidth = 3
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.beginPath()
                ctx.moveTo(8, 14.5)
                ctx.lineTo(12, 18.5)
                ctx.lineTo(20, 9.5)
                ctx.stroke()
            }
        }
    }
    MouseArea {
        id: minusArea
        width: 44; height: 44
        x: -6 - width / 2
        y: -6 - height / 2
        enabled: root.editing
        visible: enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onClicked: LyricsService.setLayoutMode(false)
    }

    // The resize grip over the bottom-right diamond.
    MouseArea {
        id: gripArea
        width: 57; height: 57
        x: root.width + 6 - width / 2
        y: root.height + 6 - height / 2
        enabled: root.editing && root.resizable && root.target !== null
        visible: enabled
        hoverEnabled: true
        cursorShape: Qt.SizeFDiagCursor
        preventStealing: true
        property real startW: 0
        property real pressX: 0
        onPressed: mouse => {
            // Scene coordinates, not card coordinates: the card moves and
            // rescales under the pointer while resizing, and a card-relative
            // baseline feeds that motion back into the width (the grip ran
            // away from the pointer and the drag dropped).
            const p = gripArea.mapToItem(null, mouse.x, mouse.y)
            gripArea.pressX = p.x
            gripArea.startW = root.target.width
        }
        onPositionChanged: mouse => {
            if (!gripArea.pressed) return
            const p = gripArea.mapToItem(null, mouse.x, mouse.y)
            const w = Math.max(root.minW, Math.min(root.maxW,
                        gripArea.startW + (p.x - gripArea.pressX)))
            root.resized(Math.round(w), root.target.height)
            root.report()
        }
        onReleased: root.moved()
    }
}
