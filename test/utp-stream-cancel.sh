set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-cancel.XXXXXXXX")
peer=
trap 'stop_children "$peer";exec 9>&-;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
. "$LIB_DIR/utp/stream.sh"
mkdir "$work/reserved"
printf owned > "$work/reserved/keep"
if utp_stream "$work/reserved" listen ::1 0 "$work/udp" </dev/null >/dev/null 2> "$work/rejected";then exit 1;fi
[ "$(cat "$work/reserved/keep")" = owned ]
if utp_stream "$work/invalid" connect ::1 0 "$work/udp" </dev/null >/dev/null 2> "$work/rejected";then exit 1;fi
[ ! -e "$work/invalid" ]
mkfifo "$work/input"
exec 9<> "$work/input"
dash test/utp-stream-peer.sh "$work/peer" listen ::1 0 "$work/udp" \
    < "$work/input" > "$work/output" 9>&- 2> "$work/log" & peer=$!
tries=0
while [ ! -s "$work/peer/input-pid" ] || [ ! -f "$work/peer/ready" ];do
    tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$peer";sleep .01
done
cat "$work/peer/children" "$work/peer/input-pid" > "$work/owned"
while IFS= read -r child;do kill -0 "$child";done < "$work/owned"
kill -TERM "$peer"
status=0;wait "$peer" || status=$?
peer=
[ "$status" -eq 143 ]
while IFS= read -r child;do
    if kill -0 "$child" 2>/dev/null;then printf 'FAIL: uTP child remains: %s\n' "$child" >&2;exit 1;fi
done < "$work/owned"
printf 'PASS: uTP cancellation stops the socket, both application workers, and a blocked input read\n'
