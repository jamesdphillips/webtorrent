# Refuse payload until the downloader forwards the other live socket contact.
set -eu
port=$1;payload=$2;piece_length=$3;subset=$4;mode=$5;record=$6;target=$7;host=$8
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pex-outgoing.XXXXXXXX")
net= read_child= writer= ticker=
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
trap 'stop_children "$ticker" "$writer" "$read_child" "$net";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
decode_pex() {
    { printf '\024\002';dd if="$work/message" bs=1 skip=2 2>/dev/null; } | od -An -v -tu1 > "$work/bytes"
    awk -v old_id=17 -v initial=0 -v source=S -v state="$work/state" \
        -v next_state="$work/next" -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/pex/wire.awk" "$work/bytes" > "$work/id"
}
mkfifo "$work/in" "$work/out"
exec 3<>"$work/out"
nc -l "$host" "$port" < "$work/out" > "$work/in" 3>&- & net=$!
exec 4<"$work/in"
if [ -n "${9-}" ];then
    . ./test/listen-port.sh
    test_listen_port "$net" "$9"
    read -r port <"$9"
    target=$(test_wait_port "$net" "$target")
fi
peer_read 68 "$work/hello"
cat "$work/hello" >&3
# Neither the false address nor the declared port may replace the dialed socket.
printf 'd4:ipv44:FAKE1:md6:ut_pexi17ee1:pi1ee' > "$work/extension"
peer_extended 0 "$work/extension"
if [ "$subset" = first ];then
    index=0;printf '\000\000\000\002\005\200' >&3
    other=0:0:0:0:0:0:0:1
else index=1;printf '\000\000\000\002\005\100' >&3;other=127.0.0.1;fi
peer_send 1
: > "$work/requests"
: > "$work/state"
forwarded=no;count=0;map=no
while peer_frame;do
    case $type in
        6)
            [ "$mode" != private ] || [ "$map" = empty ]
            [ "$length" -eq 13 ]
            set -- $(peer_values "$work/message" 3)
            [ "$1" -eq "$index" ]
            [ "$2" -eq 0 ] || [ "$2" -eq 16384 ]
            [ ! -e "$work/offset-$2" ];: > "$work/offset-$2"
            printf '%s %s %s\n' "$1" "$2" "$3" >> "$work/requests"
            printf '%s %s\n' "$1" "$2" >> "$record/$port"
            count=$((count+1)) ;;
        20)
            if [ "$mode" = private ];then
                printf '\024\000d1:mdee' > "$work/private-extension"
                cmp "$work/message" "$work/private-extension"
                map=empty;continue
            fi
            extension=$(od -An -j1 -N1 -tu1 "$work/message" | tr -d ' ')
            if [ "$extension" -eq 0 ];then
                od -An -v -tu1 "$work/message" > "$work/bytes"
                awk -f "$LIB_DIR/core/bencode.awk" -f test/pex-local-map.awk "$work/bytes"
                map=yes
            else
                [ "$extension" -eq 17 ]
                decode_pex
                [ "$(wc -l < "$work/next")" -eq 1 ]
                grep -Fx "S $other $target 0" "$work/next" >/dev/null
                mv "$work/next" "$work/state"
                added_at=$(date +%s)
                forwarded=yes
            fi ;;
    esac
    if [ "$count" -eq 2 ] && { [ "$mode" = private ] || { [ "$forwarded" = yes ] && [ "$map" = yes ]; }; };then break;fi
done
[ "$count" -eq 2 ]
if [ "${PEX_OUT_WITHDRAW-no}:$subset" = yes:first ];then . ./test/pex-outgoing-wait.sh;fi
while read -r part offset size;do
    peer_send 7 "$part" "$offset" "$size" 3> "$work/reply"
    dd if="$payload" bs=1 skip="$((part*piece_length+offset))" count="$size" 2>/dev/null >> "$work/reply"
    cat "$work/reply" >&3 & writer=$!;wait "$writer";writer=
done < "$work/requests"
if [ "${PEX_OUT_WITHDRAW-no}:$subset" = yes:last ];then
    confirmed=no
    while peer_frame;do
        [ "$type" -eq 4 ] || continue
        [ "$length" -eq 5 ];set -- $(peer_values "$work/message" 1)
        [ "$1" -eq "$index" ];confirmed=yes;break
    done
    [ "$confirmed" = yes ];exit
fi
while peer_frame;do
    [ "$type" -ne 20 ] || [ "$mode" != private ] || exit 1
done
