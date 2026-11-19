# A valid handshaken peer remains connected without requesting data.
set -eu
port=$1; info=$2; ready=$3; hello=$4
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-held-peer.XXXXXXXX")
net= read_child= sleeper=
. "$LIB_DIR/core/children.sh"
trap 'stop_children "$sleeper" "$read_child" "$net";rm -rf "$work"' 0
trap 'exit 143' INT TERM HUP
mkfifo "$work/in" "$work/out"
exec 3<>"$work/in"
nc -w 30 127.0.0.1 "$port" < "$work/in" > "$work/out" 3>&- & net=$!
exec 4<"$work/out"
. "$LIB_DIR/peer/wire.sh"
{ printf '\023BitTorrent protocol\000\000\000\000\000\000\000\000'
  openssl dgst -sha1 -binary "$info"
  printf '00000000000000000000'
} >&3
peer_read 68 "$hello"
dd if="$hello" bs=1 skip=28 count=20 2>/dev/null > "$work/hash"
openssl dgst -sha1 -binary "$info" > "$work/expected"
cmp "$work/hash" "$work/expected"
: > "$ready"
ticks=0
while kill -0 "$net" 2>/dev/null;do
    if [ "${5-auto}" = utp ] && [ "$((ticks%100))" -eq 0 ];then printf '\000\000\000\000' >&3;fi
    ticks=$((ticks+1))
    sleep .1 & sleeper=$!;wait "$sleeper";sleeper=
done
