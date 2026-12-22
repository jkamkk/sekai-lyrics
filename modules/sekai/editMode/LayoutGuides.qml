import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.common

// Layout mode's centre guides: full-screen horizontal/vertical centre
// lines (mint when the card's centre is on them), click-through via a
// one-pixel input region. The colours follow the widget's active theme,
// including cover colour. When an axis locks, a soft blurred wave spreads
// perpendicularly out from that line.
PanelWindow {
    id: win

    readonly property var baseTheme: Theme.of(screen)
    readonly property var coverTheme: ThemeSet {
        pal: LyricsService.coverPal || ThemeService.palette
    }
    readonly property var mt: (LyricsService.coverColor && LyricsService.coverPal)
        ? win.coverTheme : win.baseTheme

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

    // 0 hidden, 1 fully grown. OutBack overshoots a touch past the edges.
    property real grow: 0
    Behavior on grow {
        NumberAnimation {
            duration: win.want ? 420 : 260
            easing.type: win.want ? Easing.OutBack : Easing.InCubic
            easing.overshoot: 1.4
        }
    }

    // 0..1 expansion of the blurred lock-on wave perpendicular to each line.
    property real waveX: 0
    property real waveY: 0
    NumberAnimation {
        id: waveXAnim
        target: win; property: "waveX"
        from: 0; to: 1
        duration: 620
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: waveYAnim
        target: win; property: "waveY"
        from: 0; to: 1
        duration: 620
        easing.type: Easing.OutCubic
    }

    readonly property real cardCx: LyricsService.layoutCardX + LyricsService.layoutCardW / 2
    readonly property real cardCy: LyricsService.layoutCardY + LyricsService.layoutCardH / 2
    readonly property bool centreX: Math.abs(win.cardCx - win.width / 2) <= 12
    readonly property bool centreY: Math.abs(win.cardCy - win.height / 2) <= 12

    onWantChanged: {
        win.grow = win.want ? 1 : 0
        if (win.want) {
            if (win.centreX) waveXAnim.restart()
            if (win.centreY) waveYAnim.restart()
        }
    }
    onCentreXChanged: if (win.centreX && win.want) waveXAnim.restart()
    onCentreYChanged: if (win.centreY && win.want) waveYAnim.restart()
    Component.onCompleted: {
        win.grow = win.want ? 1 : 0
        if (win.want) {
            if (win.centreX) waveXAnim.restart()
            if (win.centreY) waveYAnim.restart()
        }
    }

    Item {
        id: guides
        anchors.fill: parent
        // The whole guide layer stays translucent so it never fights the lyrics.
        opacity: 0.65

        // Vertical centre line, growing from the centre both ways.
        Rectangle {
            x: Math.round(win.width / 2) - (win.centreX ? 1 : 0)
            width: win.centreX ? 3 : 1
            height: win.height * Math.max(0, win.grow)
            y: (win.height - height) / 2
            color: win.centreX ? win.mt.accentMint : win.mt.accentCyan
            opacity: (win.centreX ? 1.0 : 0.55) * Math.min(1, Math.max(0, win.grow) * 2)
            Behavior on opacity { NumberAnimation { duration: 140 } }
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.55
                blurMax: 16
                autoPaddingEnabled: true
            }
        }

        // Horizontal centre line.
        Rectangle {
            y: Math.round(win.height / 2) - (win.centreY ? 1 : 0)
            height: win.centreY ? 3 : 1
            width: win.width * Math.max(0, win.grow)
            x: (win.width - width) / 2
            color: win.centreY ? win.mt.accentMint : win.mt.accentCyan
            opacity: (win.centreY ? 1.0 : 0.55) * Math.min(1, Math.max(0, win.grow) * 2)
            Behavior on opacity { NumberAnimation { duration: 140 } }
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.55
                blurMax: 16
                autoPaddingEnabled: true
            }
        }

        // Vertical line locked: two blurred vertical waves travel left/right.
        Rectangle {
            visible: win.waveX > 0.001 && win.waveX < 0.999
            x: Math.round(win.width / 2) - 2 - (win.width / 2) * Math.max(0, win.waveX)
            y: 0
            width: 4
            height: win.height
            radius: width / 2
            color: win.mt.accentMint
            opacity: Math.max(0, 1 - win.waveX) * 0.85
            layer.enabled: visible
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.9
                blurMax: 24
                autoPaddingEnabled: true
            }
        }
        Rectangle {
            visible: win.waveX > 0.001 && win.waveX < 0.999
            x: Math.round(win.width / 2) - 2 + (win.width / 2) * Math.max(0, win.waveX)
            y: 0
            width: 4
            height: win.height
            radius: width / 2
            color: win.mt.accentMint
            opacity: Math.max(0, 1 - win.waveX) * 0.85
            layer.enabled: visible
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.9
                blurMax: 24
                autoPaddingEnabled: true
            }
        }

        // Horizontal line locked: two blurred horizontal waves travel up/down.
        Rectangle {
            visible: win.waveY > 0.001 && win.waveY < 0.999
            x: 0
            y: Math.round(win.height / 2) - 2 - (win.height / 2) * Math.max(0, win.waveY)
            width: win.width
            height: 4
            radius: height / 2
            color: win.mt.accentMint
            opacity: Math.max(0, 1 - win.waveY) * 0.85
            layer.enabled: visible
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.9
                blurMax: 24
                autoPaddingEnabled: true
            }
        }
        Rectangle {
            visible: win.waveY > 0.001 && win.waveY < 0.999
            x: 0
            y: Math.round(win.height / 2) - 2 + (win.height / 2) * Math.max(0, win.waveY)
            width: win.width
            height: 4
            radius: height / 2
            color: win.mt.accentMint
            opacity: Math.max(0, 1 - win.waveY) * 0.85
            layer.enabled: visible
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 0.9
                blurMax: 24
                autoPaddingEnabled: true
            }
        }
    }
}
