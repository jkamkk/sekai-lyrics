pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Standalone stand-in for SekaiPop's ThemeService: the Virtual Singer palette,
// dark following the system colour scheme (gsettings), no group picker.
Singleton {
    id: root
    readonly property var palette: ({ border: "#555473", A: "#04feee", B: "#00ffcb", deep: "#232235", rimHi: "#9796b8", bezel: "#3d3d52", wallLight: "#b3b2d4", wallMid: "#6e6d94", wallDark: "#48475f", hardware: "#191828", divider: "#e4e4ec", lens: "#4b45b5", glint: "#a9a6ff", hoverTint: "#d9fff6", boardBg: "#f3fbf9", boardDot: "#cfe6e1", lockMint: "#7fe8d8", lockPink: "#ff75ac" })
    readonly property var baseGroups: [{ id: "vs", name: "Virtual Singer", c: root.palette }]
    property bool dark: true
    readonly property bool darker: false
    readonly property string mode: root.dark ? "dark" : "light"
    readonly property var lockPalette: root.palette
    Process {
        id: scheme
        command: ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"]
        stdout: StdioCollector {
            onStreamFinished: root.dark = text.indexOf("dark") >= 0
        }
    }
    Component.onCompleted: scheme.running = true
    Timer { interval: 30000; running: true; repeat: true; onTriggered: scheme.running = true }
}
