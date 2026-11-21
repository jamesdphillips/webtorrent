# A bootstrap peer supplies PEX contacts but no metadata or payload.
set -eu
port=$1; target=$2; mode=$3; record=$4
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pex-server.XXXXXXXX")
net=
trap '[ -z "$net" ] || { kill "$net" 2>/dev/null || :;wait "$net" 2>/dev/null || :; };rm -rf "$work"' 0
trap 'exit 143' INT TERM HUP
mkfifo "$work/in" "$work/out"
exec 3<>"$work/out"
nc -l 127.0.0.1 "$port" < "$work/out" > "$work/in" 3>&- & net=$!
exec 4<"$work/in"
. "$LIB_DIR/peer/wire.sh"
peer_read 68 "$work/hello"
cat "$work/hello" >&3
peer_read 4 "$work/length"
length=$(peer_number "$work/length")
peer_read "$length" "$work/message"
if [ "$mode" = private ]; then
    printf '\024\000d1:mdee' > "$work/private-extension"
    cmp "$work/message" "$work/private-extension"
    peer_read 4 "$work/length";length=$(peer_number "$work/length")
    peer_read "$length" "$work/message"
    [ "$length" -eq 1 ] && [ "$(od -An -tu1 "$work/message")" -eq 2 ]
else
    od -An -v -tu1 "$work/message" > "$work/bytes"
    awk -f "$LIB_DIR/core/bencode.awk" -f test/pex-local-map.awk "$work/bytes"
fi
printf 'checked\n' > "$record"
id=17;[ "$mode" != disabled ] || id=0
printf 'd1:md6:ut_pexi%seee' "$id" > "$work/extension"
peer_send 20 0 0 "$(wc -c < "$work/extension")"; cat "$work/extension" >&3
{
    printf d
    if [ "$mode" != ipv6 ]; then
        printf 5:added6:
        awk -v p="$target" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(p/256),p%256}'
        printf '7:added.f1:'; printf '\022'
    fi
    printf '6:added618:'
    awk -v p="$target" 'BEGIN{for(i=0;i<15;i++)printf "%c",0;printf "%c%c%c",1,int(p/256),p%256}'
    printf e
} > "$work/extension"
extension=2;[ "$mode" != wrong-id ] || extension=17
peer_send 20 "$extension" 0 "$(wc -c < "$work/extension")"; cat "$work/extension" >&3
if [ "$mode" = dropped ]; then
    {
        printf d7:dropped6:
        awk -v p="$target" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(p/256),p%256}'
        printf 8:dropped618:
        awk -v p="$target" 'BEGIN{for(i=0;i<15;i++)printf "%c",0;printf "%c%c%c",1,int(p/256),p%256}'
        printf e
    } > "$work/extension"
    peer_send 20 2 0 "$(wc -c < "$work/extension")";cat "$work/extension" >&3
fi
peer_send 1
peer_send 0
sleep .2
