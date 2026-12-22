
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Standalone stand-in for SekaiPop's ThemeService: appearance light / dark /
// auto (auto follows the system colour scheme via gsettings), no group
// picker. The palette is the baked-in cover one below, unless a matugen colours
// file is present (see README "Matugen colours"), in which case the palette
// is derived from its Material You roles and follows the file as it changes.
// Missing or unreadable file: the built-in palette, silently. The appearance
// choice persists in settings.json.
Singleton {
    id: root
    // The built-in palette: the cover colours of Azumi Takahashi's
    // 「キミの記憶 -Reload-」, baked in as the default (2026-12-22).
    readonly property var defaultPalette: ({ border: "#17174f", A: "#24b7f5", B: "#7575ff", deep: "#0c0c22", rimHi: "#8282c9", bezel: "#11113c", wallLight: "#aaaadf", wallMid: "#3838c2", wallDark: "#141446", hardware: "#09091a", divider: "#e8e8ed", lens: "#1d7ca5", glint: "#a8e2fa", hoverTint: "#e5f6fe", boardBg: "#f2fbfe", boardDot: "#cee3f0", lockMint: "#24b7f5", lockPink: "#7575ff" })
    readonly property var palette: root.matugenPalette || root.defaultPalette
    readonly property var baseGroups: [{ id: "cover", name: "キミの記憶", c: root.defaultPalette }]
    property string appearance: "auto"
    property bool systemDark: true
    readonly property bool dark: root.appearance === "dark" ? true
        : root.appearance === "light" ? false : root.systemDark
    readonly property bool darker: false
    readonly property string mode: root.dark ? "dark" : "light"
    readonly property var lockPalette: root.palette
    function setAppearance(v) {
        const next = (v === "light" || v === "dark") ? v : "auto"
        root.appearance = next
        SettingsService.set("appearance", next)
    }
    property bool appearanceLoaded: false
    Connections {
        target: SettingsService
        function onDataChanged() {
            if (root.appearanceLoaded) return
            const v = String(SettingsService.get("appearance") || "")
            if (v === "light" || v === "dark" || v === "auto") {
                root.appearance = v
                root.appearanceLoaded = true
            }
        }
    }
    Process {
        id: scheme
        command: ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"]
        stdout: StdioCollector {
            onStreamFinished: root.systemDark = text.indexOf("dark") >= 0
        }
    }
    Component.onCompleted: scheme.running = true
    Timer { interval: 30000; running: true; repeat: true; onTriggered: scheme.running = true }

    // ===== matugen colours =====
    // First readable of the two usual spots wins. The file is watched, so a
    // matugen run recolours the widget live; deleting it falls back.
    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    property var matugenColors: null
    readonly property var matugenPalette: root.buildMatugenPalette(root.matugenColors)

    function readMatugen() {
        const text = cacheFile.loaded ? cacheFile.text()
            : configFile.loaded ? configFile.text() : ""
        let parsed = null
        try { parsed = text ? JSON.parse(text) : null } catch (e) { parsed = null }
        root.matugenColors = parsed
    }
    FileView {
        id: cacheFile
        path: root.cacheHome + "/matugen/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readMatugen()
        onLoadFailed: root.readMatugen()
    }
    FileView {
        id: configFile
        path: root.configHome + "/matugen/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readMatugen()
        onLoadFailed: root.readMatugen()
    }

    // One scheme's roles as { role_name: "#rrggbb" }, accepting the shapes
    // matugen templates produce: values as plain hex strings or { hex: ... },
    // keys snake_case or camelCase.
    function roles(scheme) {
        if (!scheme || typeof scheme !== "object") return null
        const out = ({})
        for (const k in scheme) {
            const v = scheme[k]
            const hex = typeof v === "string" ? v : (v && typeof v.hex === "string" ? v.hex : "")
            if (/^#[0-9a-fA-F]{6}$/.test(hex))
                out[k.replace(/([a-z0-9])([A-Z])/g, "$1_$2").toLowerCase()] = hex.toLowerCase()
        }
        return out
    }

    // The palette is mode-independent (ThemeSet derives the light and dark
    // surfaces from it, whichever appearance is picked), so like SekaiPop's
    // own matugen mapping it takes the dark scheme's light accents and dark
    // containers plus the light scheme's pale tones. Cover colour still
    // repaints over this per track, exactly as over the built-in palette.
    function buildMatugenPalette(d) {
        if (!d || typeof d !== "object") return null
        const dk = root.roles(d.dark || (d.colors && d.colors.dark))
        const lt = root.roles(d.light || (d.colors && d.colors.light))
        if (!dk || !lt) return null
        const need = [
            [dk, ["primary", "on_primary", "primary_container", "secondary", "secondary_container", "tertiary", "inverse_primary", "outline"]],
            [lt, ["primary", "primary_container", "secondary_container", "surface", "surface_variant"]]
        ]
        for (let i = 0; i < need.length; i++)
            for (let j = 0; j < need[i][1].length; j++)
                if (!need[i][0][need[i][1][j]])
                    return null
        return {
            border: dk.primary_container,                          // outlines, shadows, dark text
            A: dk.primary,
            B: dk.tertiary,
            deep: Qt.darker(Qt.color(dk.on_primary), 1.2),
            hoverTint: Qt.tint(Qt.color(lt.primary_container), Qt.rgba(1, 1, 1, 0.55)),
            divider: lt.surface_variant,
            boardBg: lt.surface,
            boardDot: lt.secondary_container,
            rimHi: dk.outline,
            bezel: Qt.darker(Qt.color(dk.primary_container), 1.35),
            wallLight: dk.secondary,
            wallMid: lt.primary,
            wallDark: dk.secondary_container,
            hardware: Qt.darker(Qt.color(dk.on_primary), 1.7),
            lens: dk.inverse_primary,
            glint: dk.primary,
            lockMint: dk.tertiary,
            lockPink: dk.secondary
        }
    }
}
