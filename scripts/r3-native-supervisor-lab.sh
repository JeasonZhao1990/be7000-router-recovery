#!/bin/sh
# Stage 3 lifecycle prototype. LAB ONLY; no network, Docker or boot actions.
# Usage: sh r3-native-supervisor-lab.sh [normal|recover|rollback|child-exit]
# Production adapter is deliberately not connected.
set -eu
umask 077
MODE=${1:-normal}
case "$MODE" in normal|recover|rollback|child-exit) ;; *) exit 64;; esac
D=$(mktemp -d /tmp/r3-supervisor-lab.XXXXXX)
CHILD=
CHILD_START=
STATE=INIT
ROLLBACK_DONE=0
RESTORES=0

proc_start() {
    [ -r "/proc/$1/stat" ] || return 1
    # Strip pid and comm (which may contain spaces); starttime is field 20 of suffix.
    sed 's/^.*) //' "/proc/$1/stat" 2>/dev/null | awk '{print $20}'
}
owned_child() {
    [ -n "$CHILD" ] && [ -n "$CHILD_START" ] &&
        [ "$(proc_start "$CHILD" || true)" = "$CHILD_START" ] &&
        kill -0 "$CHILD" 2>/dev/null
}
state() {
    STATE=$1
    printf '%s\n' "$STATE" > "$D/state"
    printf 'STATE=%s\n' "$STATE"
}
stop_child() {
    if owned_child; then
        kill -TERM "$CHILD" 2>/dev/null || true
        # Mock child is a single sleep executable; no unrelated processes targeted.
        for i in 1 2 3; do
            owned_child || break
            sleep 1
        done
        if owned_child; then kill -KILL "$CHILD" 2>/dev/null || true; fi
    fi
    if [ -n "$CHILD" ]; then wait "$CHILD" 2>/dev/null || true; fi
    CHILD=
    CHILD_START=
}
cleanup() {
    stop_child
    rm -f "$D/state"
    rmdir "$D" 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' HUP TERM

# Mock adapter: real implementations require current device recovery source.
guard() { printf 'LAB_GUARD_OK\n'; }
restore() {
    RESTORES=$((RESTORES+1))
    printf 'LAB_RESTORE_ATTEMPT=%s\n' "$RESTORES"
    return 0
}
health() {
    owned_child || return 1
    case "$MODE:$RESTORES" in
        recover:1|rollback:*) return 1 ;;
        *) return 0 ;;
    esac
}
rollback() {
    [ "$ROLLBACK_DONE" -eq 0 ] || return 0
    ROLLBACK_DONE=1
    state ROLLING_BACK
    stop_child
    # Real adapter must restore old R3 and its current network recovery entry,
    # retain WAN guards, verify local data path, and only then report success.
    printf 'LAB_DOCKER_R3_ROLLBACK_SIMULATED\n'
    state ROLLED_BACK
}
state PREFLIGHT
guard
state STARTING
sleep 30 &
CHILD=$!
CHILD_START=$(proc_start "$CHILD" || true)
owned_child || { rollback; exit 1; }
state RESTORING
restore || { rollback; exit 1; }
if [ "$MODE" = child-exit ]; then
    stop_child
    rollback
    exit 0
fi
if ! health; then
    state RECOVERING
    # One bounded retry of network restoration; no endless restart loop.
    if ! restore || ! health; then
        rollback
        exit 0
    fi
fi
state RUNNING
printf 'LAB_SERVICE_HEALTHY\n'
# Finite simulation, never a persistent service.
stop_child
state STOPPED
