#!/usr/bin/env bash
# One-command installer for the standalone desktop lyrics widget.
#   curl -fsSL https://raw.githubusercontent.com/jkamkk/lyrics-standalone/main/install.sh | bash
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/jkamkk/lyrics-standalone.git}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.config/quickshell/lyrics-standalone}"

err() { printf 'error: %s\n' "$*" >&2; }
note() { printf '%s\n' "$*"; }

# --- environment checks -----------------------------------------------------
if [ "$(uname -s)" != "Linux" ]; then
    err "this widget needs Linux (Wayland + layer-shell); $(uname -s) is not supported."
    exit 1
fi

if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    err "no Wayland session detected (\$WAYLAND_DISPLAY is empty)."
    err "It needs a Wayland compositor with layer-shell support (Hyprland works best;"
    err "GNOME, X11, Windows and macOS cannot run it). Log into a Wayland session and retry."
    exit 1
fi

missing=0
if ! command -v git >/dev/null 2>&1; then
    err "git is not installed. Arch: sudo pacman -S git   Debian/Ubuntu: sudo apt install git"
    missing=1
fi
if ! command -v qs >/dev/null 2>&1; then
    err "Quickshell (qs) is not installed. Arch (AUR): yay -S quickshell-git"
    err "Other distros: see https://quickshell.org for packages / build instructions."
    missing=1
fi
if ! command -v python3 >/dev/null 2>&1; then
    err "python3 is not installed (needed for QRC/KRC decoding and word segmentation)."
    err "Arch: sudo pacman -S python   Debian/Ubuntu: sudo apt install python3"
    missing=1
fi
if ! command -v curl >/dev/null 2>&1; then
    err "curl is not installed (the lyric providers fetch over curl)."
    err "Arch: sudo pacman -S curl   Debian/Ubuntu: sudo apt install curl"
    missing=1
fi
[ "$missing" -eq 0 ] || exit 1

command -v jq >/dev/null 2>&1 || \
    note "note: jq not found; some helper scripts use it (Arch: sudo pacman -S jq)."

# --- clone or update --------------------------------------------------------
if [ -d "$INSTALL_DIR/.git" ]; then
    note "Updating existing install in $INSTALL_DIR ..."
    git -C "$INSTALL_DIR" pull --ff-only
elif [ -e "$INSTALL_DIR" ]; then
    err "$INSTALL_DIR already exists but is not a git checkout; refusing to overwrite it."
    err "Move it aside and re-run, or set INSTALL_DIR to another path."
    exit 1
else
    note "Cloning into $INSTALL_DIR ..."
    mkdir -p "$(dirname "$INSTALL_DIR")"
    git clone "$REPO_URL" "$INSTALL_DIR"
fi

# --- optional dependencies (never auto-installed) ---------------------------
if ! python3 -c 'import jieba, icu' >/dev/null 2>&1; then
    note "optional: jieba + PyICU give dictionary word segmentation for Chinese/Japanese"
    note "          lines (rule-based fallback otherwise):  pip install --user jieba PyICU"
fi
if command -v fc-list >/dev/null 2>&1 && ! fc-list | grep -qi 'Maple Mono'; then
    note "optional: the Maple Mono NF CN font is the default lyrics font; the settings"
    note "          font picker can install it in one click, or pick any installed font."
fi

# --- done -------------------------------------------------------------------
cat <<EOF

Installed. Start it with:

    qs -c lyrics-standalone

Hyprland autostart (add to hyprland.conf):

    exec-once = qs -c lyrics-standalone

The gear / source icon by the song title opens the source picker and
settings; turn on Layout mode there to drag and resize the card.
EOF
