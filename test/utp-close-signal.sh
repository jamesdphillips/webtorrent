set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;export LIB_DIR
if [ "$#" -eq 0 ];then
    for shell in dash /bin/sh;do dash test/utp-close-signal.sh "$shell";done
    exit 0
fi
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-close.XXXXXXXX")
peer=;actors=
cleanup() {
    for owned in "$peer" $actors;do [ -z "$owned" ] || kill -KILL "$owned" 2>/dev/null || :;done
    [ -z "$peer" ] || wait "$peer" 2>/dev/null || :
    exec 9>&-
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
mkfifo "$work/input";exec 9<>"$work/input"
"$1" -c '
    . "$LIB_DIR/utp/stream.sh"
    # Mark entry, then restore the real child supervisor before stopping actors.
    stop_children() {
        : > "$utp_root/closing"
        . "$LIB_DIR/core/children.sh"
        stop_children "$@"
    }
    utp_stream_exec "$@"
' stream "$work/stream" listen ::1 0 "$work/udp" < "$work/input" > "$work/output" 9>&- 2> "$work/log" & peer=$!
tries=0
until [ -f "$work/stream/ready" ] && [ -s "$work/stream/input-pid" ];do
    tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$peer";sleep .01
done
actors=$(cat "$work/stream/children" "$work/stream/input-pid")
watcher=$(sed -n '4p' "$work/stream/children")
[ "$(ps -o ppid= -p "$watcher" | tr -d ' ')" = "$peer" ]
kill -STOP "$watcher"
kill -TERM "$peer"
tries=0
until [ -f "$work/stream/closing" ];do tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$peer";sleep .01;done
# Cleanup must wait for the paused watcher; a second signal cannot skip it.
sleep .05
kill -TERM "$peer";sleep .05
kill -0 "$peer" 2>/dev/null || { printf 'FAIL: repeated TERM interrupted uTP cleanup\n' >&2;exit 1; }
kill -CONT "$watcher"
tries=0
while kill -0 "$peer" 2>/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .025;done
status=0;wait "$peer" || status=$?;peer=
[ "$status" -eq 143 ]
tries=0
while :;do
    alive=no
    for actor in $actors;do if kill -0 "$actor" 2>/dev/null;then alive=yes;fi;done
    [ "$alive" = yes ] || break
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .025
done
actors=
printf 'PASS: %s repeated TERM preserves uTP cleanup and retires socket actors\n' "$1"
