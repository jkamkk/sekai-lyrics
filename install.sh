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
    note "warning: no Wayland session detected (\$WAYLAND_DISPLAY is empty)."
    note "The widget needs a Wayland compositor with layer-shell support (Hyprland"
    note "works best; GNOME, X11, Windows and macOS cannot run it). Continuing so"
    note "an update can still be pulled; a manually started widget will not be"
    note "restarted from here."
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


# --- restarting a running widget after an update ----------------------------
# A running widget keeps the old QML/shaders in memory until it restarts, so
# an update that only pulls leaves the old code on screen and looks like it
# did nothing. After a pull that actually moved HEAD, restart it: the
# systemd user service if that is what is running, otherwise a manually
# started qs that points at this install (and only that one - a full shell
# such as sekaipop-widgets must never be touched).
restart_state=not-applicable

widget_pids() {
    local proc pid arg prev base matched
    local install_dir="${INSTALL_DIR%/}"
    local -a argv
    for proc in /proc/[0-9]*; do
        pid="${proc#/proc/}"
        [ "$pid" = "$$" ] && continue
        [ -O "$proc" ] || continue
        [ -r "$proc/cmdline" ] || continue
        mapfile -d '' -t argv < "$proc/cmdline" 2>/dev/null || continue
        [ "${#argv[@]}" -gt 0 ] || continue
        base="${argv[0]##*/}"
        case "$base" in qs|quickshell) ;; *) continue ;; esac
        matched=0
        prev=""
        for arg in "${argv[@]:1}"; do
            case "$prev" in
                -p|--path)   [ "${arg%/}" = "$install_dir" ] && matched=1 ;;
                -c|--config) [ "$arg" = "sekai-lyrics" ] && matched=1 ;;
            esac
            case "$arg" in
                --path=*)          [ "${arg#--path=}" = "$install_dir" ] && matched=1 ;;
                --config=sekai-lyrics) matched=1 ;;
            esac
            [ "$matched" = 1 ] && break
            prev="$arg"
        done
        [ "$matched" = 1 ] && printf '%s\n' "$pid"
    done
}

restart_running_widget() {
    if command -v systemctl >/dev/null 2>&1 \
        && systemctl --user is-active --quiet sekai-lyrics.service 2>/dev/null; then
        note "Restarting sekai-lyrics.service so the new code takes effect ..."
        if systemctl --user restart sekai-lyrics.service; then
            local waited=0
            while [ "$waited" -lt 50 ]; do
                systemctl --user is-active --quiet sekai-lyrics.service 2>/dev/null && break
                sleep 0.1
                waited=$((waited + 1))
            done
            if systemctl --user is-active --quiet sekai-lyrics.service 2>/dev/null; then
                restart_state=restarted
                note "Restarted. The updated widget is running."
                return
            fi
        fi
        restart_state=failed
        err "the update was pulled, but restarting sekai-lyrics.service failed."
        err "Restart it manually:  systemctl --user restart sekai-lyrics.service"
        return
    fi

    local -a pids=()
    mapfile -t pids < <(widget_pids)
    if [ "${#pids[@]}" -eq 0 ]; then
        restart_state=not-running
        return
    fi

    if [ -z "${WAYLAND_DISPLAY:-}" ]; then
        restart_state=manual
        err "the update was pulled, but there is no Wayland session here, so the"
        err "running widget (pid ${pids[*]}) was left alone and still runs the old code."
        err "Restart it manually from your session:  kill ${pids[*]}; sekai-lyrics"
        return
    fi

    note "Restarting the running widget (pid ${pids[*]}) so the new code takes effect ..."
    kill -TERM "${pids[@]}" 2>/dev/null || true
    local waited=0 alive=1 pid
    while [ "$waited" -lt 50 ]; do
        alive=0
        for pid in "${pids[@]}"; do
            kill -0 "$pid" 2>/dev/null && alive=1
        done
        [ "$alive" = 0 ] && break
        sleep 0.1
        waited=$((waited + 1))
    done
    if [ "$alive" = 1 ]; then
        restart_state=failed
        err "the running widget did not stop within 5 seconds; not starting a duplicate."
        err "Stop it and start the updated one manually:  kill ${pids[*]}; sekai-lyrics"
        return
    fi

    if [ -z "${XDG_RUNTIME_DIR:-}" ] && [ -d "/run/user/$(id -u)" ]; then
        export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    fi
    setsid "$HOME/.local/bin/sekai-lyrics" >/dev/null 2>&1 </dev/null &
    sleep 2
    local -a new_pids=()
    mapfile -t new_pids < <(widget_pids)
    if [ "${#new_pids[@]}" -gt 0 ]; then
        restart_state=restarted
        note "Restarted. The updated widget is running (pid ${new_pids[*]})."
    else
        restart_state=failed
        err "the update was pulled, but the widget did not stay up after restarting."
        err "Start it manually to see the error:  sekai-lyrics"
    fi
}

# --- clone or update --------------------------------------------------------
install_mode=fresh
updated=0
if [ -d "$INSTALL_DIR/.git" ]; then
    install_mode=update
    note "Updating existing install in $INSTALL_DIR ..."
    head_before="$(git -C "$INSTALL_DIR" rev-parse HEAD)"
    if ! git -C "$INSTALL_DIR" pull --ff-only; then
        err "update failed: $INSTALL_DIR has local changes or diverged history."
        err "Keep your changes:  git -C \"$INSTALL_DIR\" stash   then re-run this installer"
        err "Or start clean:     mv \"$INSTALL_DIR\" \"$INSTALL_DIR.bak\"   then re-run this installer"
        exit 1
    fi
    head_after="$(git -C "$INSTALL_DIR" rev-parse HEAD)"
    [ "$head_before" != "$head_after" ] && updated=1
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

# --- restart a running widget so an update actually takes effect ------------
if [ "$install_mode" = update ] && [ "$updated" = 1 ]; then
    restart_running_widget
fi

# --- done -------------------------------------------------------------------
gear_note="The gear / source icon by the song title opens the source picker and
settings; turn on Layout mode there to drag and resize the card."

if [ "$install_mode" = fresh ]; then
    cat <<EOF

Installed. Start it with:

    sekai-lyrics

Hyprland autostart (add to hyprland.conf):

    exec-once = sekai-lyrics

$gear_note
EOF
elif [ "$updated" = 0 ]; then
    cat <<EOF

Already up to date. Nothing changed, so a running widget was left as is.

$gear_note
EOF
elif [ "$restart_state" = restarted ]; then
    cat <<EOF

Updated and restarted. The new code is in effect.

$gear_note
EOF
elif [ "$restart_state" = not-running ]; then
    cat <<EOF

Updated. The widget was not running; start it with:

    sekai-lyrics

Hyprland autostart (add to hyprland.conf):

    exec-once = sekai-lyrics

$gear_note
EOF
elif [ "$restart_state" = manual ]; then
    cat <<EOF

Updated, but the running widget still has the old code loaded.
Restart it manually as shown above for the update to take effect.

$gear_note
EOF
else
    err "updated, but the widget could not be restarted automatically (see above)."
    exit 1
fi
