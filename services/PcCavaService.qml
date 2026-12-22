pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.modules.common

// The audio tap for the lyrics widget's rhythm effects, ported from SekaiPop's
// PcCavaService: cava with scripts/cava/cava-pc.conf (50 bands, 0..1000),
// the same energy / loudness / beat maths. The widget asks for the tap with
// `demand(+1)` / `demand(-1)` (LyricsWidget.qml) and cava runs only while a
// widget wants it AND something is playing, so an idle desktop pays nothing.
// cava is a required dependency: without it these stay zero and the beat
// pulse, sway and climax effects are dead.
Singleton {
    id: root

    // How many widgets want the tap right now (each one counts itself once).
    property int widgetDemand: 0

    // Overall music energy (0 .. 1) with low-end bass emphasis, for rhythm breathing
    property real energy: 0
    // Full-spectrum psychoacoustic loudness (0 .. 1), measuring genuine song climax & vocal intensity
    property real loudness: 0
    // Adaptive beat transient (0 .. 1): how far the low end has risen above its own slow bed.
    // `energy` is an absolute level and pins near 1 on loud masters; this only rises on hits.
    property real beat: 0
    property real _bassBed: 0
    property real _prevBass: 0
    property bool _beatPrimed: false

    function demand(delta) {
        root.widgetDemand = Math.max(0, root.widgetDemand + delta)
    }

    readonly property bool anyPlaying: {
        const list = Mpris.players.values
        for (let i = 0; i < list.length; i++) {
            if (list[i].playbackState === MprisPlaybackState.Playing)
                return true
        }
        return false
    }

    readonly property bool wanted: root.widgetDemand > 0 && root.anyPlaying

    readonly property string conf: Directories.script("cava/cava-pc.conf")

    Process {
        id: cava
        running: root.wanted
        command: ["setpriv", "--pdeathsig", "TERM", "nice", "-n", "5", "cava", "-p", root.conf]

        stdout: SplitParser {
            onRead: data => {
                // One pass, one array per frame (cava sends up to 60 a second): the numbers as
                // cava sent them. Anything that is not a number (the empty piece after the
                // last ";") is dropped.
                const parts = data.split(";")
                const bands = []
                for (let i = 0; i < parts.length; i++) {
                    const v = parseFloat(parts[i])
                    if (!isNaN(v))
                        bands.push(v)
                }
                if (bands.length > 0) {
                    // 1. Bass & lower midrange kick (bands 0..14 of 50) for rhythm bounce
                    var sum = 0
                    var count = Math.min(16, bands.length)
                    for (var b = 0; b < count; b++)
                        sum += bands[b]
                    var curE = Math.min(1.0, (sum / count) / 280.0)
                    root.energy = root.energy * 0.35 + curE * 0.65

                    // 1b. Adaptive beat: measure the kick against the current bass bed instead
                    // of against a fixed ceiling, so brick-walled songs breathe on the beat
                    // instead of sitting permanently at maximum.
                    var bassNow = (sum / count) / 1000.0
                    if (!root._beatPrimed) {
                        root._beatPrimed = true
                        root._bassBed = bassNow
                        root._prevBass = bassNow
                        root.beat = 0
                    } else {
                        root._bassBed += (bassNow - root._bassBed) * 0.018
                        var beatRise = Math.max(0, bassNow - root._bassBed)
                        var beatDenom = Math.max(0.035, root._bassBed * 0.40)
                        var beatLevel = Math.max(0, Math.min(1, (beatRise - 0.006) / beatDenom))
                        // Only strike while the low end is climbing. Without this, a loud, sustained
                        // passage holds `beat` at 1.0 for seconds and the marker's beat trigger never
                        // re-arms; a flat plateau must decay between hits.
                        var beatSlope = Math.max(0, bassNow - root._prevBass)
                        root._prevBass = bassNow
                        var climbNorm = Math.max(0.012, root._bassBed * 0.07)
                        var beatClimb = Math.max(0, Math.min(1, (beatSlope - 0.002) / climbNorm))
                        var beatTarget = beatLevel * beatClimb
                        var beatK = beatTarget > root.beat ? 0.42 : 0.11
                        root.beat += (beatTarget - root.beat) * beatK
                    }

                    // 2. Full-spectrum active energy across top 16 dominant bands
                    var sorted = bands.slice().sort(function(a, b) { return b - a })
                    var activeSum = 0
                    var topCount = Math.min(16, sorted.length)
                    for (var k = 0; k < topCount; k++)
                        activeSum += sorted[k]
                    var rawActive = activeSum / (topCount * 1.0)
                    // Normalizes to 0..1 range with 420.0 standard ceiling
                    var curL = Math.min(1.0, rawActive / 420.0)
                    root.loudness = root.loudness * 0.35 + curL * 0.65
                }
            }
        }

        onRunningChanged: {
            if (!cava.running) {
                root.energy = 0
                root.loudness = 0
                root.beat = 0
                root._bassBed = 0
                root._prevBass = 0
                root._beatPrimed = false
            }
        }
    }
}
