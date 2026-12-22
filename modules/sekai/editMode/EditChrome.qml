import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Layout mode's outfit for the card: a cyan outline (mint and thicker while
// gripped), a circular mint-to-cyan DONE key on the top-left, and a concave
// rounded resize grip hugging the bottom-right corner.
// Draws nothing, and takes no clicks, while layout mode is off; dragging
// is the widget's own dragArea, gated on the same switch (EditMode stub).
// While dragging, the card snaps to the screen centre (each axis on its
// own, within 12 px) and reports its rect for the centre guides.
Item {
    id: root
    property var theme: null
    readonly property var mt: theme || Theme.of(QsWindow.window)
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

    // Top-left done button: circular mint-to-cyan key, same material as SekaiPop's DONE.
    Item {
        id: doneBadge
        width: donePill.width
        height: donePill.height
        x: (root.target && root.target.x < width) ? 6 : -width / 2
        y: (root.target && root.target.y < height) ? 6 : -height / 2
        z: 1
        scale: doneArea.pressed ? 0.94 : (doneArea.containsMouse ? 1.08 : 1)
        Behavior on scale {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        Pill {
            id: donePill
            width: 34
            height: 34
            cornerRadius: 17
            ringWidth: 3
            shadowDx: 0
            shadowDy: 3
            pressed: doneArea.pressed
            outlineColor: root.mt.line
            shadowColor: root.mt.lineShadow
            ringColorTop: root.mt.ringWhite
            ringColorBottom: root.mt.ringWhite
            fillGradient: Gradient {
                GradientStop { position: 0.0; color: root.mt.accentMint }
                GradientStop { position: 1.0; color: root.mt.accentCyan }
            }

            Text {
                anchors.centerIn: parent
                text: "check"
                font.family: "Material Symbols Rounded"
                font.pixelSize: 19
                color: root.mt.colBorder
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
    MouseArea {
        id: doneArea
        anchors.fill: doneBadge
        z: 2
        enabled: root.editing
        visible: enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onClicked: LyricsService.setLayoutMode(false)
    }

    // Bottom-right resize handle: a concave rounded grip hugging the card's
    // bottom-right corner, like the Apple window corner resize affordance.
    Item {
        id: gripVisual
        readonly property real cr: Math.max(10, Math.min(18, root.mt.radiusOuter - 1))
        readonly property real pad: 8
        readonly property real s: cr + pad
        width: s
        height: s
        x: root.width - s + 4
        y: root.height - s + 4
        z: 2
        scale: gripArea.pressed ? 0.94 : (gripArea.containsMouse ? 1.06 : 1)
        transformOrigin: Item.BottomRight
        Behavior on scale {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        // Soft glow under the grip on hover/press.
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: (gripArea.containsMouse || gripArea.pressed) ? 0.3 : 0
            layer.enabled: opacity > 0.001
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.9
                blurMax: 18
                autoPaddingEnabled: true
            }
            Behavior on opacity { NumberAnimation { duration: 160 } }

            ShapePath {
                strokeColor: root.mt.accentMint
                strokeWidth: 14
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: gripVisual.s
                startY: gripVisual.pad
                PathArc {
                    x: gripVisual.pad
                    y: gripVisual.s
                    radiusX: gripVisual.cr
                    radiusY: gripVisual.cr
                    useLargeArc: false
                    direction: PathArc.Clockwise
                }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            // Dark outline.
            ShapePath {
                strokeColor: root.mt.colBorder
                strokeWidth: 10
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: gripVisual.s
                startY: gripVisual.pad
                PathArc {
                    x: gripVisual.pad
                    y: gripVisual.s
                    radiusX: gripVisual.cr
                    radiusY: gripVisual.cr
                    useLargeArc: false
                    direction: PathArc.Clockwise
                }
            }
            // Theme-coloured concave band.
            ShapePath {
                strokeColor: root.mt.accentMint
                strokeWidth: 6
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: gripVisual.s
                startY: gripVisual.pad
                PathArc {
                    x: gripVisual.pad
                    y: gripVisual.s
                    radiusX: gripVisual.cr
                    radiusY: gripVisual.cr
                    useLargeArc: false
                    direction: PathArc.Clockwise
                }
            }
            // Thin highlight along the inside of the curve.
            ShapePath {
                strokeColor: Qt.rgba(1, 1, 1, 0.45)
                strokeWidth: 1.4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: gripVisual.s
                startY: gripVisual.pad
                PathArc {
                    x: gripVisual.pad
                    y: gripVisual.s
                    radiusX: gripVisual.cr
                    radiusY: gripVisual.cr
                    useLargeArc: false
                    direction: PathArc.Clockwise
                }
            }
        }
    }

    Rectangle {
        id: gripTag
        visible: gripArea.pressed || gripArea.containsMouse
        width: gripText.implicitWidth + 16
        height: 24
        radius: 8
        x: gripVisual.x + gripVisual.width / 2 - width / 2
        y: gripVisual.y - height - 6
        z: 3
        color: root.mt.chipFill
        border.width: 1
        border.color: root.mt.line
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Text {
            id: gripText
            anchors.centerIn: parent
            text: Math.round(root.target ? root.target.width : 0) + " px"
            color: root.mt.chipInk
            font.family: root.mt.fontFamily
            font.pixelSize: 11
            font.weight: Font.ExtraBold
            font.styleName: root.mt.fontStyleBold
        }
    }

    MouseArea {
        id: gripArea
        width: 48; height: 48
        x: gripVisual.x + gripVisual.width / 2 - width / 2
        y: gripVisual.y + gripVisual.height / 2 - height / 2
        z: 4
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
