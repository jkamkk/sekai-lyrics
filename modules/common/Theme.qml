pragma Singleton
import QtQuick
import qs.services
// The one theme standalone (no per-monitor themes): Theme.of() returns itself.
ThemeSet {
    id: theme
    function of(w) { return theme }
}
