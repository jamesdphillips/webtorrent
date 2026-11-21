# Require a full request window, then reply in reverse order.
set -eu
port=$1; payload=$2; piece_length=$3; mode=$4; record=$5
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pipeline-server.XXXXXXXX")
net= probe= writer=
cleanup() {
    for child in "$writer" "$probe" "$net"; do
        [ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' INT TERM HUP
mkfifo "$work/in" "$work/out"
exec 3<>"$work/out"
nc -l 127.0.0.1 "$port" < "$work/out" > "$work/in" 3>&- & net=$!
exec 4<"$work/in"
if [ -n "${6-}" ];then . ./test/listen-port.sh;test_listen_port "$net" "$6";fi
. ./lib/peer/wire.sh
send_block() {
    peer_send 7 "$part" "$offset" "$size" 3> "$work/reply"
    cat "$work/block" >> "$work/reply"
    cat "$work/reply" >&3 & writer=$!
    wait "$writer";writer=
}
peer_read 68 "$work/hello"
cat "$work/hello" >&3
printf '\000\000\000\001\001' >&3
total=$(wc -c < "$payload")
index=0
while [ "$((index*piece_length))" -lt "$total" ]; do
    left=$((total-index*piece_length)); [ "$left" -le "$piece_length" ] || left=$piece_length
    sent=0
    while [ "$sent" -lt "$left" ]; do
        count=$(((left-sent+16383)/16384)); [ "$count" -le 8 ] || count=8
        received=0
        while [ "$received" -lt "$count" ]; do
            peer_read 4 "$work/length"
            length=$(peer_number "$work/length")
            [ "$length" -le 16384 ]
            [ "$length" -ne 0 ] || continue
            peer_read "$length" "$work/message"
            type=$(od -An -N1 -tu1 "$work/message")
            [ "$type" -eq 6 ] || continue
            [ "$length" -eq 13 ]
            set -- $(od -An -v -tu1 "$work/message" | awk '
                {for(i=1;i<=NF;i++)b[++n]=$i}
                END{for(i=2;i<=13;i++){v=v*256+b[i];if((i-1)%4==0){printf "%.0f ",v;v=0}}}')
            size=$((left-sent)); [ "$size" -le 16384 ] || size=16384
            [ "$1 $2 $3" = "$index $sent $size" ]
            printf '%s %s %s\n' "$1" "$2" "$3" > "$work/$received"
            received=$((received+1)); sent=$((sent+size))
        done
        dd bs=1 count=4 <&4 > "$work/probe" 2>/dev/null & probe=$!
        sleep .1
        kill "$probe" 2>/dev/null || :; wait "$probe" 2>/dev/null || :; probe=
        [ ! -s "$work/probe" ]
        printf '%s %s\n' "$index" "$count" >> "$record"
        printf '\000\000\000\000' >&3
        case $mode in
            short) printf '\000\000\000\002\007\000' >&3; printf 'sent short\n' >> "$record";exit ;;
            oversized) printf '\000\020\000\001' >&3; printf 'sent oversized\n' >> "$record";exit ;;
            flood) awk 'BEGIN{for(i=0;i<1028;i++)printf "%c",0}' >&3; printf 'sent flood\n' >> "$record";exit ;;
        esac
        while [ "$received" -gt 0 ]; do
            received=$((received-1)); read -r part offset size < "$work/$received"
            if [ "$mode" = wrong-index ]; then part=$((part+1)); fi
            if [ "$mode" = unsolicited ]; then offset=$sent; fi
            if [ "$mode" = unaligned ]; then offset=$((offset+1)); fi
            dd if="$payload" bs=1 skip="$((index*piece_length+offset))" count="$size" 2>/dev/null > "$work/block"
            if [ "$mode" = corrupt ]; then printf X | dd of="$work/block" bs=1 count=1 conv=notrunc 2>/dev/null; fi
            if [ "$mode" = wrong-size ]; then size=$((size+1)); printf X >> "$work/block"; fi
            send_block
            printf 'sent %s\n' "$mode" >> "$record"
            case $mode in wrong-index|unsolicited|unaligned|wrong-size) exit ;; esac
            if [ "$mode" = duplicate ]; then send_block;fi
        done
    done
    index=$((index+1))
done
# Keep the socket open until the client closes it.
while peer_read 4 "$work/length"; do
    length=$(peer_number "$work/length")
    [ "$length" -le 16384 ] && peer_read "$length" "$work/message" || break
done
