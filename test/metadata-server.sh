# Deliberately invalid metadata; the wire handshake still matches the target hash.
set -eu
port=$1
mode=$2
LIB_DIR=$PWD/lib
sent=${3-/dev/null}
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-metadata-peer.XXXXXXXX")
net=
cleanup() {
    [ -z "$net" ] || { kill "$net" 2>/dev/null || :; wait "$net" 2>/dev/null || :; }
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' INT TERM HUP
. ./lib/peer/wire.sh
. ./lib/peer/hello.sh
mkfifo "$work/in" "$work/out"
exec 3<>"$work/out"
nc -l 127.0.0.1 "$port" < "$work/out" > "$work/in" 3>&- & net=$!
exec 4<"$work/in"
peer_read 68 "$work/hello" || exit 1
dd if="$work/hello" bs=1 count=48 2>/dev/null >&3
printf abcdefghijklmnopqrst >&3
printf 'd6:lengthi0e4:name4:evil12:piece lengthi16e6:pieces0:e' > "$work/metadata"
actual_size=$(wc -c < "$work/metadata" | tr -d ' ')
size=$actual_size
[ "$mode" != oversized ] || size=16777217
printf 'd1:md11:ut_metadatai7ee13:metadata_sizei%see' "$size" > "$work/extension"
peer_extended 0 "$work/extension"
[ "$mode" != oversized ] || : > "$sent"
while peer_frame; do
    [ "$type" -eq 20 ] || continue
    id=$(od -An -j1 -N1 -tu1 "$work/message" | tr -d ' ')
    [ "$id" -eq 7 ] || continue
    part=0
    [ "$mode" != wrong-part ] || part=1
    { printf 'd8:msg_typei1e5:piecei%se10:total_sizei%see' "$part" "$actual_size"
      cat "$work/metadata"
    } > "$work/extension"
    peer_extended 1 "$work/extension"
    : > "$sent"
done
