set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
work=$(mktemp -d /tmp/webtorrent-peer-reader-fds.XXXXXXXX)
read_child=;sink=
clean(){ stop_children "$read_child" "$sink";exec 3>&- 4<&-;rm -rf "$work"; }
trap clean 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/send" "$work/receive"
exec 3<>"$work/send" 4<>"$work/receive"
(
    exec 6<"$work/send"
    : >"$work/sink-ready"
    cat <&6 >"$work/sent"
    : >"$work/send-eof"
) 3>&- 4<&- &sink=$!
tries=0
until [ -f "$work/sink-ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .02;done
peer_prefix
exec 3>&-
tries=0
until [ -f "$work/send-eof" ];do
    tries=$((tries+1))
    [ "$tries" -lt 100 ] || { printf 'FAIL: pending peer reader retains the send FIFO writer\n' >&2;exit 1; }
    sleep .02
done
kill -0 "$read_child"
wait "$sink";sink=
printf '\000\377\012\015' >&4
wait "$read_child";read_child=
printf '\000\377\012\015' >"$work/expected"
cmp "$work/expected" "$work/length"
[ ! -s "$work/sent" ]
printf 'PASS: pending peer reader releases unused send writer and preserves binary input\n'
