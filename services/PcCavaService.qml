pragma Singleton
import QtQuick
import Quickshell
// No cava standalone: the audio-reactive sway/pulse reads zero, as it does
// in SekaiPop whenever cava is not running.
Singleton {
    readonly property real loudness: 0
    readonly property real energy: 0
    readonly property real beat: 0
    function demand(n) {}
}
