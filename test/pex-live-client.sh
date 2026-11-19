# Hold a handshaken connection, declare a listen port, and record received PEX.
set -eu
port=$1;info=$2;work=$3;host=$4;listen=$5;id=$6
LIB_DIR=$PWD/lib
mkdir "$work"
net= read_child=
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
trap 'stop_children "$read_child" "$net"' 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/in" "$work/out"
exec 3<>"$work/in"
nc -w 100 "$host" "$port" < "$work/in" > "$work/out" 3>&- & net=$!
exec 4<"$work/out"
{ printf '\023BitTorrent protocol\000\000\000\000\000\020\000\000'
  openssl dgst -sha1 -binary "$info"
  printf '00000000000000000000'
} >&3
peer_read 68 "$work/hello"
printf 'd4:ipv44:FAKE1:md6:ut_pexi%see1:pi%see' "$id" "$listen" > "$work/extension"
peer_extended 0 "$work/extension"
: > "$work/ready"
: > "$work/state"
count=0
while peer_frame;do
    [ "$type" -eq 20 ] || continue
    extension=$(od -An -j1 -N1 -tu1 "$work/message" | tr -d ' ')
    [ "$extension" -ne 0 ] || { cp "$work/message" "$work/map";continue; }
    [ "$extension" -eq 17 ] || [ "$extension" -eq 23 ] || exit 1
    count=$((count+1))
    cp "$work/message" "$work/update.$count"
    { printf '\024\002';dd if="$work/message" bs=1 skip=2 2>/dev/null; } | od -An -v -tu1 > "$work/bytes"
    awk -v old_id=17 -v initial=0 -v source=S -v state="$work/state" \
        -v next_state="$work/next" -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/pex/wire.awk" \
        "$work/bytes" > "$work/id"
    mv "$work/next" "$work/state"
    date +%s > "$work/time.$count"
    printf '%s\n' "$count" > "$work/updates"
done
