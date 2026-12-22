pragma Singleton
import QtQuick
import Quickshell
Singleton {
    readonly property var fallbackScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
}
