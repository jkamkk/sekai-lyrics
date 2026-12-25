import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.modules.sekai.desktopWidgets
import qs.modules.sekai.editMode

// Standalone desktop lyrics: the SekaiPop lyrics widget on its own.
//   qs -c lyrics-standalone
//   qs -c lyrics-standalone ipc call lyrics toggle|picker|refresh|...
ShellRoot {
    id: shellRoot

    Loader {
        id: lyricsLoader
        active: LyricsService.loaded && LyricsService.shown
        sourceComponent: LyricsWidget {}
    }
    Variants {
        model: Quickshell.screens
        LayoutGuides {}
    }
    Loader {
        active: LyricsService.pickerOpen
        sourceComponent: LyricsSources {}
    }

    IpcHandler {
        target: "lyrics"
        function toggle(): void { LyricsService.setShown(!LyricsService.shown) }
        function show(): void { LyricsService.setShown(true) }
        function hide(): void { LyricsService.setShown(false) }
        function nudge(ms: int): void { LyricsService.nudge(ms) }
        function nudgeAll(ms: int): void { LyricsService.nudgeAll(ms) }
        function resetSync(): void { LyricsService.setTrackOffset(0); LyricsService.setSync(0) }
        function refresh(): void { LyricsService.refresh() }
        function search(title: string, artist: string): string { return LyricsService.searchAs(artist, title) ? "searching: " + title + (artist !== "" ? " - " + artist : "") : "nothing playing" }
        function unsearch(): string { return LyricsService.clearSearch() ? "back to the player's title" : "no search to undo" }
        function words(on: bool): void { LyricsService.setWords(on) }
        function lineMode(on: bool): void { LyricsService.setWords(!on) }
        function hideNotes(on: bool): void { LyricsService.setHideNotes(on) }
        function source(id: string): string { return LyricsService.setPreferred(id) ? "source: " + id : "unknown source: " + id }
        function use(id: string): string { return LyricsService.setTrackSource(id, true) ? "this track: " + id : "unknown source: " + id }
        function sources(): string { return LyricsService.sourceReport() }
        function pin(): string {
            LyricsService.toggleAlwaysOnTop()
            return "pin: " + (LyricsService.alwaysOnTop ? "on" : "off")
        }
        function translation(): string {
            LyricsService.toggleTranslation()
            return "translation: " + (LyricsService.showTranslation ? "on" : "off")
                + (LyricsService.translationAvailable ? "" : " (no source has one)")
        }
        function coverColor(on: bool): string {
            LyricsService.setCoverColor(on)
            return "cover color: " + (LyricsService.coverColor ? "on" : "off")
        }
        function charRise(on: bool): string {
            LyricsService.setCharRise(on)
            return "char rise: " + (LyricsService.charRise ? "on" : "off")
        }
        function markerJump(on: bool): string {
            LyricsService.setMarkerJump(on)
            return "marker jump: " + (LyricsService.markerJump ? "on" : "off")
        }
        function markerStand(on: bool): string {
            LyricsService.setMarkerStand(on)
            return "marker stand: " + (LyricsService.markerStand ? "on" : "off")
        }
        function softShadow(on: bool): string {
            LyricsService.setSoftShadow(on)
            return "soft shadow: " + (LyricsService.softShadow ? "on" : "off")
        }
        function foilGlow(on: bool): string {
            LyricsService.setFoilGlow(on)
            return "foil glow: " + (LyricsService.foilGlow ? "on" : "off")
        }
        function outlineShadow(on: bool): string {
            LyricsService.setOutlineShadow(on)
            return "outline & hard shadow: " + (LyricsService.outlineShadow ? "on" : "off")
        }
        function holoPaint(on: bool): string {
            LyricsService.setHoloPaint(on)
            return "holo paint: " + (LyricsService.holoPaint ? "on" : "off")
        }
        function motion(v: string): string {
            LyricsService.setMotionStyle(v)
            return "motion: " + LyricsService.motionStyle
        }
        function backend(v: string): string {
            const restarting = LyricsService.setRenderBackend(v)
            return "render backend: " + LyricsService.renderBackend
                + (restarting ? " (restarting)" : "")
        }
        function picker(): void { LyricsService.togglePicker("", -1, -1) }
        function layout(on: bool): string {
            LyricsService.setLayoutMode(on)
            return "layout mode: " + (LyricsService.layoutMode ? "on" : "off")
        }
        function debug(): void { LyricsService.debug = !LyricsService.debug }
        function resetPosition(): void {
            if (lyricsLoader.item) lyricsLoader.item.resetPosition()
        }
    }
}
