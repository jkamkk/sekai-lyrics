#!/bin/sh
# Helper for LyricsService.qml: switch the render backend and restart the
# widget on it right away. QSG_RHI_BACKEND is read before QML loads, so a
# backend change is a process restart; this script is the part that has to
# outlive the old process (and, when the widget runs as the systemd user
# service, its cgroup -- a plain child would be killed by the restart).
#
#   render-backend-restart.sh <backend> <backend-file> <launcher> <unit>
#       <launcher-text> <unit-text> <shell-dir> <own-pid> <service-mode>
#       <state-file>
#
# The state snapshot is already saved by the time this runs (LyricsService
# waits for its saver). Order here: backend file and start paths first,
# then the restart, so the new process cannot read a stale file. The new
# process gets QSG_RHI_BACKEND set explicitly (manual start) or from the
# backend file (service unit), never an inherited override.
#
# If Vulkan was picked and the new process does not answer ipc within the
# grace period (driver without Vulkan, Qt aborting in RHI init, a crash
# loop under Restart=on-failure), fall back to OpenGL: backend file and
# the saved renderBackend are put back and the widget is started once
# more, so a bad backend cannot lock the user out of the settings.
# OpenGL failing gets no fallback -- there is nothing safer to fall to.

# First run is a child of the widget: re-exec detached. systemd-run puts
# us in a transient unit outside the service cgroup; it does not inherit
# the caller's environment, so pass the session variables the restart and
# a manual relaunch need. Without systemd, setsid is enough for the
# manual path (nothing kills our cgroup then).
if [ -z "$SEKAI_BACKEND_DETACHED" ]; then
    # Args go through files, not the systemd-run command line: systemd
    # unit parsing collapses "$$" to "$", which would corrupt the unit
    # template (its ExecStart needs literal $$ for the shell).
    _tmp=$(mktemp -d "${TMPDIR:-/tmp}/sekai-lyrics-backend.XXXXXX") || exit 1
    _i=1
    for _a in "$@"; do
        printf '%s' "$_a" > "$_tmp/$_i"
        _i=$((_i + 1))
    done
    if command -v systemd-run >/dev/null 2>&1; then
        _setenv=""
        for _v in WAYLAND_DISPLAY DISPLAY XDG_RUNTIME_DIR QT_QPA_PLATFORM \
                  HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS \
                  XDG_CONFIG_HOME XDG_STATE_HOME; do
            eval "_val=\${$_v:-}"
            [ -n "$_val" ] && _setenv="$_setenv --setenv=$_v=$_val"
        done
        # Word splitting of $_setenv is intended; session values have no spaces.
        # shellcheck disable=SC2086
        if systemd-run --user --collect --quiet $_setenv -- \
                env SEKAI_BACKEND_DETACHED=1 sh "$0" --args-dir "$_tmp"; then
            exit 0
        fi
    fi
    exec setsid -f env SEKAI_BACKEND_DETACHED=1 sh "$0" --args-dir "$_tmp"
fi

if [ "$1" = "--args-dir" ]; then
    _tmp=$2
    backend=$(cat "$_tmp/1")
    backend_file=$(cat "$_tmp/2")
    launcher_path=$(cat "$_tmp/3")
    unit_path=$(cat "$_tmp/4")
    launcher_text=$(cat "$_tmp/5")
    unit_text=$(cat "$_tmp/6")
    shell_dir=$(cat "$_tmp/7")
    own_pid=$(cat "$_tmp/8")
    service_mode=$(cat "$_tmp/9")
    state_file=$(cat "$_tmp/10")
    rm -rf "$_tmp"
else
    backend=$1
    backend_file=$2
    launcher_path=$3
    unit_path=$4
    launcher_text=$5
    unit_text=$6
    shell_dir=$7
    own_pid=$8
    service_mode=$9
    state_file=${10}
fi

write_backend() {
    mkdir -p "$(dirname "$backend_file")" 2>/dev/null
    printf '%s\n' "$1" > "$backend_file"
}

# Bring the start paths up to date: an existing launcher is rewritten only
# when it is one of ours (the old two-line script or the current template,
# marker comment and all) -- a hand-edited launcher is left alone. An
# existing autostart unit of ours is rewritten to the current template and
# reloaded; whether it is enabled does not change.
update_start_paths() {
    if [ -f "$launcher_path" ] && { grep -q '^# sekai-lyrics launcher' "$launcher_path" \
            || { [ "$(wc -l < "$launcher_path")" -eq 2 ] \
                 && grep -Eq '^exec qs -p ".*" "\$@"$' "$launcher_path"; }; }; then
        printf '%s\n' "$launcher_text" > "$launcher_path" && chmod +x "$launcher_path"
    fi
    if [ -f "$unit_path" ] && grep -q 'Description=Sekai Lyrics' "$unit_path" \
            && grep -q 'sekai-lyrics' "$unit_path"; then
        printf '%s\n' "$unit_text" > "$unit_path" \
            && systemctl --user daemon-reload 2>/dev/null
    fi
}

# Put the saved setting back to OpenGL after a Vulkan fallback, so the
# settings row and the backend file agree. The state JSON is compact.
revert_saved_backend() {
    [ -f "$state_file" ] \
        && sed -i 's/"renderBackend":"vulkan"/"renderBackend":"opengl"/' "$state_file"
}

# Health: the new process answers an ipc call for the backend it already
# has (a same-value set is a no-op, so this cannot restart it again).
ipc_ok() {
    [ -n "$1" ] && [ "$1" != "0" ] \
        && timeout 3 qs ipc --pid "$1" call lyrics backend "$2" >/dev/null 2>&1
}

# Wait for the service instance to answer. Fail early on a crash loop.
wait_service() {
    _restarts_before=$(systemctl --user show sekai-lyrics.service \
        -p NRestarts --value 2>/dev/null)
    _i=0
    while [ "$_i" -lt 15 ]; do
        _pid=$(systemctl --user show sekai-lyrics.service \
            -p MainPID --value 2>/dev/null)
        ipc_ok "$_pid" "$1" && return 0
        _restarts=$(systemctl --user show sekai-lyrics.service \
            -p NRestarts --value 2>/dev/null)
        if [ -n "$_restarts_before" ] && [ -n "$_restarts" ] \
                && [ "$_restarts" -ge $((_restarts_before + 2)) ]; then
            return 1
        fi
        sleep 1
        _i=$((_i + 1))
    done
    return 1
}

# Manual relaunch. Under systemd the new instance gets its own transient
# unit: as a plain child of this helper it would sit in the helper's
# transient cgroup and be killed when the helper exits. Without systemd,
# setsid plus a pid file (the inner sh writes its pid, then execs qs).
manual_unit=""
manual_pid=""
launch_manual() {
    manual_unit=""
    manual_pid=""
    if command -v systemd-run >/dev/null 2>&1; then
        manual_unit="sekai-lyrics-manual-$$-$(date +%s)"
        _setenv="--setenv=QSG_RHI_BACKEND=$1"
        for _v in WAYLAND_DISPLAY DISPLAY XDG_RUNTIME_DIR QT_QPA_PLATFORM \
                  HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS \
                  XDG_CONFIG_HOME XDG_STATE_HOME; do
            eval "_val=\${$_v:-}"
            [ -n "$_val" ] && _setenv="$_setenv --setenv=$_v=$_val"
        done
        # shellcheck disable=SC2086
        if systemd-run --user --collect --quiet --unit="$manual_unit" \
                $_setenv -- qs -p "$shell_dir" >/dev/null 2>&1; then
            _i=0
            while [ "$_i" -lt 5 ]; do
                manual_pid=$(systemctl --user show "$manual_unit.service" \
                    -p MainPID --value 2>/dev/null)
                [ -n "$manual_pid" ] && [ "$manual_pid" != "0" ] && break
                sleep 1
                _i=$((_i + 1))
            done
            return 0
        fi
        manual_unit=""
    fi
    _pid_file=$(mktemp "${TMPDIR:-/tmp}/sekai-lyrics-pid.XXXXXX") || return 1
    QSG_RHI_BACKEND=$1 setsid sh -c \
        'printf %s $$ > "$1"; exec qs -p "$2"' sh "$_pid_file" "$shell_dir" \
        >/dev/null 2>&1 &
    _i=0
    while [ "$_i" -lt 5 ]; do
        manual_pid=$(cat "$_pid_file" 2>/dev/null)
        [ -n "$manual_pid" ] && break
        sleep 1
        _i=$((_i + 1))
    done
    rm -f "$_pid_file"
    [ -n "$manual_pid" ]
}

stop_manual() {
    if [ -n "$manual_unit" ]; then
        systemctl --user stop "$manual_unit.service" 2>/dev/null
    elif [ -n "$manual_pid" ]; then
        kill "$manual_pid" 2>/dev/null
    fi
}

wait_manual() {
    _i=0
    while [ "$_i" -lt 15 ]; do
        ipc_ok "$manual_pid" "$1" && return 0
        # Died outright: no point waiting out the grace period.
        if [ -n "$manual_pid" ] && ! kill -0 "$manual_pid" 2>/dev/null; then
            sleep 1
            ipc_ok "$manual_pid" "$1" && return 0
            return 1
        fi
        sleep 1
        _i=$((_i + 1))
    done
    return 1
}

write_backend "$backend"
update_start_paths

# Service restart only when this instance really is the service's main
# process; a second, manually started instance takes the manual path and
# leaves the service alone.
use_service=0
if [ "$service_mode" = "1" ] && command -v systemctl >/dev/null 2>&1; then
    _main_pid=$(systemctl --user show sekai-lyrics.service \
        -p MainPID --value 2>/dev/null)
    [ -n "$own_pid" ] && [ "$_main_pid" = "$own_pid" ] && use_service=1
fi

if [ "$use_service" = "1" ]; then
    systemctl --user restart sekai-lyrics.service
    if wait_service "$backend"; then
        exit 0
    fi
    if [ "$backend" = "vulkan" ]; then
        write_backend opengl
        revert_saved_backend
        systemctl --user restart sekai-lyrics.service
    fi
    exit 0
fi

# Manual path: stop this instance (only if the pid still looks like qs --
# never kill a recycled pid), then relaunch on the new backend.
case "$own_pid" in
    ''|*[!0-9]*) exit 0 ;;  # No pid: files are written, next start applies.
esac
if [ -r "/proc/$own_pid/cmdline" ]; then
    _cmd=$(tr '\0' ' ' < "/proc/$own_pid/cmdline")
    case "$_cmd" in
        *qs\ *|*/qs\ *|*quickshell*) ;;
        *) exit 0 ;;
    esac
    kill "$own_pid" 2>/dev/null
    _i=0
    while [ "$_i" -lt 5 ] && kill -0 "$own_pid" 2>/dev/null; do
        sleep 1
        _i=$((_i + 1))
    done
    kill -9 "$own_pid" 2>/dev/null
fi

if launch_manual "$backend" && wait_manual "$backend"; then
    exit 0
fi
if [ "$backend" = "vulkan" ]; then
    stop_manual
    write_backend opengl
    revert_saved_backend
    launch_manual opengl
fi
exit 0
