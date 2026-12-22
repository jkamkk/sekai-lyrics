pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Standalone settings: one JSON file, dotted keys ("lyrics.spicyKey") nested.
// ~/.config/lyrics-standalone/settings.json
Singleton {
    id: root
    property var data: ({})
    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/lyrics-standalone"
    function get(key) {
        let o = root.data
        for (const part of String(key).split(".")) {
            if (!o || typeof o !== "object") return ""
            o = o[part]
        }
        return o === undefined || o === null ? "" : o
    }
    function flag(key) { return root.get(key) === true }
    function set(key, value) {
        const parts = String(key).split(".")
        const copy = JSON.parse(JSON.stringify(root.data || {}))
        let o = copy
        for (let i = 0; i < parts.length - 1; i++) {
            if (typeof o[parts[i]] !== "object" || o[parts[i]] === null) o[parts[i]] = {}
            o = o[parts[i]]
        }
        o[parts[parts.length - 1]] = value
        root.data = copy
        writer.command = ["bash", "-c", 'mkdir -p "$1" && printf %s "$2" > "$1/settings.json"', "_", root.dir, JSON.stringify(copy, null, 2)]
        writer.running = true
    }
    Process { id: writer }
    Process {
        id: reader
        command: ["cat", root.dir + "/settings.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.data = JSON.parse(text) } catch (e) { root.data = ({}) }
            }
        }
    }
    Component.onCompleted: reader.running = true
}
