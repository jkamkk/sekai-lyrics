import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.common

// Layout mode's centre guides: full-screen horizontal/vertical centre
// lines (mint when the card's centre is on them), click-through via a
// one-pixel input region, copied from SekaiPop's EditGuides. They grow
// out from the centre with an elastic ease (EditGuides' guide grow:
// 260 ms OutCubic, diamond pop 420 ms OutBack overshoot 3) and shrink
// back the same way; the window stays mapped until the shrink ends.
PanelWindow {
    id: win
    readonly property var mt: Theme.of(screen)
    required property var modelData
    screen: modelData
    readonly property string screenName: win.screen ? win.screen.name : ""
    readonly property bool want: LyricsService.layoutMode
        && (LyricsService.layoutScreen === "" || LyricsService.layoutScreen === win.screenName)
    visible: win.want || win.grow > 0.001
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lyrics-layout-guides"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    mask: Region { item: hole }
    Item { id: hole; x: 0; y: 0; width: 1; height: 1 }

    // 0 hidden, 1 fully grown. OutBack overshoots a touch past the edges,
    // which reads as the lines springing out from the centre diamond.
    property real grow: 0
    Behavior on grow {
        NumberAnimation {
            duration: win.want ? 420 : 260
            easing.type: win.want ? Easing.OutBack : Easing.InCubic
            easing.overshoot: 1.4
        }
    }
    onWantChanged: win.grow = win.want ? 1 : 0
    Component.onCompleted: win.grow = win.want ? 1 : 0

    readonly property real cardCx: LyricsService.layoutCardX + LyricsService.layoutCardW / 2
    readonly property real cardCy: LyricsService.layoutCardY + LyricsService.layoutCardH / 2
    readonly property bool onCentreX: Math.abs(win.cardCx - win.width / 2) <= 12
    readonly property bool onCentreY: Math.abs(win.cardCy - win.height / 2) <= 12

    // vertical centre line, growing from the centre both ways
    Rectangle {
        x: Math.round(win.width / 2) - (win.onCentreX ? 1 : 0)
        width: win.onCentreX ? 3 : 1
        height: win.height * Math.max(0, win.grow)
        y: (win.height - height) / 2
        color: win.onCentreX ? win.mt.accentMint : win.mt.accentCyan
        opacity: (win.onCentreX ? 0.95 : 0.45) * Math.min(1, Math.max(0, win.grow) * 2)
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }
    // horizontal centre line
    Rectangle {
        y: Math.round(win.height / 2) - (win.onCentreY ? 1 : 0)
        height: win.onCentreY ? 3 : 1
        width: win.width * Math.max(0, win.grow)
        x: (win.width - width) / 2
        color: win.onCentreY ? win.mt.accentMint : win.mt.accentCyan
        opacity: (win.onCentreY ? 0.95 : 0.45) * Math.min(1, Math.max(0, win.grow) * 2)
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }
    // centre diamond, popping in with the lines
    Rectangle {
        width: 13; height: 13; radius: 3; rotation: 45
        x: win.width / 2 - width / 2
        y: win.height / 2 - height / 2
        scale: Math.max(0, win.grow)
        color: (win.onCentreX && win.onCentreY) ? win.mt.accentMint : win.mt.accentCyan
        border.width: 2
        border.color: win.mt.colBorder
        opacity: 0.9 * Math.min(1, Math.max(0, win.grow) * 2)
        antialiasing: true
    }
}
