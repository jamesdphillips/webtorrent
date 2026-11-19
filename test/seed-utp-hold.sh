set -eu
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
port=$1;info=$2;ready=$3;binary=$4
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-held.XXXXXXXX")
net=;read_child=;sleeper=
trap 'stop_children "$sleeper" "$read_child" "$net";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/in" "$work/out"
exec 3<>"$work/in"
LIB_DIR=$LIB_DIR /bin/sh -c '. "$LIB_DIR/utp/stream.sh";utp_stream_exec "$@"' utp-stream \
    "$work/stream" connect ::1 "$port" "$binary" < "$work/in" > "$work/out" 3>&- & net=$!
exec 4<"$work/out"
{
    printf '\023BitTorrent protocol\000\000\000\000\000\000\000\000'
    openssl dgst -sha1 -binary "$info"
    printf 00000000000000000000
} >&3
peer_read 68 "$work/hello"
dd if="$work/hello" bs=1 skip=28 count=20 2>/dev/null > "$work/hash"
openssl dgst -sha1 -binary "$info" > "$work/expected"
cmp "$work/hash" "$work/expected"
: > "$ready"
while kill -0 "$net" 2>/dev/null;do sleep .1 & sleeper=$!;wait "$sleeper";sleeper=;done
