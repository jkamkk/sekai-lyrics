#!/usr/bin/env bash
# One-command installer for the standalone desktop lyrics widget.
#   curl -fsSL https://raw.githubusercontent.com/jkamkk/sekai-lyrics/main/install.sh | bash
#
# It checks every dependency the full effect needs and, if any is missing,
# prints the exact install commands for your distro and stops. It never
# runs sudo itself.
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/jkamkk/sekai-lyrics.git}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.config/quickshell/sekai-lyrics}"

err() { printf 'error: %s\n' "$*" >&2; }
note() { printf '%s\n' "$*"; }

usage() {
    cat <<'USAGE'
Usage: install.sh [--help]

Installs or updates the standalone desktop lyrics widget.
Takes no options. Environment overrides:
  INSTALL_DIR   where to clone (default ~/.config/quickshell/sekai-lyrics)
  REPO_URL      git remote to clone from
USAGE
}
for arg in "$@"; do
    case "$arg" in
        -h|--help) usage; exit 0 ;;
        *) err "unknown argument: $arg"; usage >&2; exit 1 ;;
    esac
done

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

# --- distro -----------------------------------------------------------------
distro=generic
if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    case " ${ID:-} ${ID_LIKE:-} " in
        *" arch "*) distro=arch ;;
        *" debian "*|*" ubuntu "*) distro=debian ;;
        *" fedora "*|*" rhel "*) distro=fedora ;;
    esac
fi

# --- required dependencies (full effect) ------------------------------------
# qs (Quickshell)        the shell itself
# cava                   audio tap: beat pulse / sway / climax effects
# python3 + jieba + PyICU  QRC/KRC decoding, Chinese/Japanese word segmentation
# curl                   lyric providers fetch over curl
# git                    this installer clones / updates with it
# jq                     cached-provider lookup in lyrics-cache.sh
# Optional: hyprctl (Hyprland) for the cursor probe and pin/focus
# behaviour; other wlroots compositors run with those parts degraded.
# wpctl + pw-dump        PipeWire/WirePlumber output-latency compensation
# setpriv (util-linux)   cava / helper processes die with the shell
# fc-list (fontconfig)   font detection for the picker
# Fonts: Google Sans Flex (UI text), Material Symbols Rounded (icon fallback).
#        Maple Mono NF CN (default lyrics font) is optional: the settings
#        font picker installs it in one click, this script does not.
missing=()
for cmd in qs cava python3 curl git jq wpctl pw-dump setpriv fc-list; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done
if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import jieba' >/dev/null 2>&1 || missing+=("python-jieba")
    python3 -c 'import icu' >/dev/null 2>&1 || missing+=("python-pyicu")
fi
if command -v fc-list >/dev/null 2>&1; then
    fonts="$(fc-list : family 2>/dev/null || true)"
    grep -qiF "Google Sans Flex" <<<"$fonts" || missing+=("font:Google Sans Flex")
    grep -qiF "Material Symbols Rounded" <<<"$fonts" || missing+=("font:Material Symbols Rounded")
fi

if [ "${#missing[@]}" -gt 0 ]; then
    err "missing dependencies for the full effect: ${missing[*]}"
    err "install them first (this script does not run sudo), then re-run:"
    case "$distro" in
        arch)
            err "  sudo pacman -S --needed quickshell cava python python-jieba python-pyicu curl git jq wireplumber pipewire util-linux fontconfig ttf-material-symbols-variable"
            ;;
        debian)
            err "  sudo apt install cava python3 python3-jieba python3-icu curl git jq wireplumber pipewire util-linux fontconfig"
            err "  # Quickshell is not in Debian/Ubuntu repos; see https://quickshell.org"
            ;;
        fedora)
            err "  sudo dnf install cava python3 python3-jieba python3-pyicu curl git jq wireplumber pipewire util-linux fontconfig"
            err "  # Quickshell: see https://quickshell.org for packages / build instructions"
            ;;
        *)
            err "  install: quickshell, cava, python3 + jieba + PyICU, curl, git, jq,"
            err "           wireplumber (wpctl), pipewire (pw-dump),"
            err "           util-linux (setpriv), fontconfig (fc-list)"
            err "  Quickshell packages / build instructions: https://quickshell.org"
            ;;
    esac
    err "  # Google Sans Flex (UI font, SIL OFL): download from Google Fonts and"
    err "  # drop the .ttf into ~/.local/share/fonts, then run: fc-cache -f"
    if [ "$distro" != arch ]; then
        err "  # Material Symbols Rounded (icon font, Apache-2.0): no package in"
        err "  # your distro repos; download variablefont/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf from"
        err "  # https://github.com/google/material-design-icons and drop it into"
        err "  # ~/.local/share/fonts, then run: fc-cache -f"
    fi
    exit 1
fi

# --- clone or update --------------------------------------------------------
if [ -d "$INSTALL_DIR/.git" ]; then
    note "Updating existing install in $INSTALL_DIR ..."
    if ! git -C "$INSTALL_DIR" pull --ff-only; then
        err "update failed: $INSTALL_DIR has local changes or diverged history."
        err "Keep your changes:  git -C \"$INSTALL_DIR\" stash   then re-run this installer"
        err "Or start clean:     mv \"$INSTALL_DIR\" \"$INSTALL_DIR.bak\"   then re-run this installer"
        exit 1
    fi
elif [ -e "$INSTALL_DIR" ]; then
    err "$INSTALL_DIR already exists but is not a git checkout; refusing to overwrite it."
    err "Move it aside and re-run, or set INSTALL_DIR to another path."
    exit 1
else
    note "Cloning into $INSTALL_DIR ..."
    mkdir -p "$(dirname "$INSTALL_DIR")"
    git clone "$REPO_URL" "$INSTALL_DIR"
fi

# --- launcher ---------------------------------------------------------------
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/sekai-lyrics" <<LAUNCHER
#!/bin/sh
# sekai-lyrics launcher: render backend from the settings file (OpenGL unless Vulkan was picked).
if [ -z "\$QSG_RHI_BACKEND" ]; then
    _backend_file="\${XDG_CONFIG_HOME:-\$HOME/.config}/lyrics-standalone/render-backend"
    _backend=\$(cat "\$_backend_file" 2>/dev/null)
    case "\$_backend" in
        vulkan) QSG_RHI_BACKEND=vulkan ;;
        *) QSG_RHI_BACKEND=opengl ;;
    esac
    export QSG_RHI_BACKEND
fi
exec qs -p "$INSTALL_DIR" "\$@"
LAUNCHER
chmod +x "$HOME/.local/bin/sekai-lyrics"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) note "~/.local/bin is not on PATH; add it to use the sekai-lyrics command." ;; esac

# --- optional ---------------------------------------------------------------
command -v hyprctl >/dev/null 2>&1 || \
    note "optional: hyprctl (Hyprland) enables the cursor probe and pin/focus behaviour; without it those parts are degraded."
command -v matugen >/dev/null 2>&1 || \
    note "optional: matugen colours are picked up automatically if a matugen colours file exists."
command -v gsettings >/dev/null 2>&1 || \
    note "optional: gsettings (glib2) lets the auto appearance follow the system colour scheme."

# --- done -------------------------------------------------------------------
cat <<EOF

Installed. Start it with:

    sekai-lyrics

Hyprland autostart (add to hyprland.conf):

    exec-once = sekai-lyrics

The gear / source icon by the song title opens the source picker and
settings; turn on Layout mode there to drag and resize the card.
EOF
