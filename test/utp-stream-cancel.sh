set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-cancel.XXXXXXXX")
peer=
cleanup() {
    stop_children "$peer"
    for owned in "$work"/owned-*;do
        [ -f "$owned" ] || continue
        while IFS= read -r child;do stop_children "$child";done < "$owned"
    done
    exec 9>&-
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
. "$LIB_DIR/utp/stream.sh"
mkdir "$work/reserved"
printf owned > "$work/reserved/keep"
if utp_stream "$work/reserved" listen ::1 0 "$work/udp" </dev/null >/dev/null 2> "$work/rejected";then exit 1;fi
[ "$(cat "$work/reserved/keep")" = owned ]
if utp_stream "$work/invalid" connect ::1 0 "$work/udp" </dev/null >/dev/null 2> "$work/rejected";then exit 1;fi
[ ! -e "$work/invalid" ]
case ${1-both} in
    both) signals='TERM KILL' ;;
    TERM|KILL) signals=$1 ;;
    *) exit 1 ;;
esac
mkfifo "$work/input"
exec 9<> "$work/input"
for signal in $signals;do
    root=$work/$signal
    dash test/utp-stream-peer.sh "$root" listen ::1 0 "$work/udp" \
        < "$work/input" > "$work/output" 9>&- 2> "$work/log" & peer=$!
    tries=0
    while [ ! -s "$root/input-pid" ] || [ ! -f "$root/ready" ];do
        tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$peer";sleep .01
    done
    cat "$root/children" "$root/input-pid" > "$work/owned-$signal"
    while IFS= read -r child;do kill -0 "$child";done < "$work/owned-$signal"
    kill -"$signal" "$peer"
    status=0;wait "$peer" || status=$?
    peer=
    if [ "$signal" = TERM ];then expected=143;else expected=137;fi
    [ "$status" -eq "$expected" ]
    tries=0
    while :;do
        alive=no
        while IFS= read -r child;do
            if kill -0 "$child" 2>/dev/null;then alive=yes;fi
        done < "$work/owned-$signal"
        [ "$alive" = yes ] || break
        tries=$((tries+1))
        if [ "$tries" -ge 100 ];then printf 'FAIL: uTP children remain after %s\n' "$signal" >&2;exit 1;fi
        sleep .01
    done
done
printf 'PASS: uTP TERM and KILL cleanup, socket, application workers, blocked read, and isolated public calls\n'
