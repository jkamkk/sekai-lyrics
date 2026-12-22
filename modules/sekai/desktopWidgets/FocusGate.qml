import QtQuick
import qs.services

// Standalone Focus Mode, simplified from SekaiPop's: while a window is on
// this monitor's workspace the widget is hidden (want goes false, reveal
// fades out) unless it is pinned on top -- LyricsWidget ORs alwaysOnTop
// into want itself. Layout mode and the open picker keep it shown so
// neither can be stranded behind a window. No staggered return, no
// suspend/unload: one widget, nothing to stagger.
Item {
    property string widgetId: ""
    property string screenName: ""
    readonly property bool hidden: FocusService.busyOn(screenName)
        && !LyricsService.layoutMode && !LyricsService.pickerOpen
    readonly property bool show: !hidden
    readonly property bool suspended: false
}
