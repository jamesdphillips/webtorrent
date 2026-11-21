# Fixed v1 peer: only serve the piece subset named by the test.
set -eu
port=$1
payload=$2
piece_length=$3
subset=$4
mode=${5-good}
barrier=${6-}
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-server.XXXXXXXX")
net= read_child=
cleanup() {
    [ -z "$read_child" ] || { kill "$read_child" 2>/dev/null || :;wait "$read_child" 2>/dev/null || :; }
    [ -z "$net" ] || { kill "$net" 2>/dev/null || :; wait "$net" 2>/dev/null || :; }
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' INT TERM HUP
mkfifo "$work/in" "$work/out"
exec 3<>"$work/out"
nc -l 127.0.0.1 "$port" < "$work/out" > "$work/in" 3>&- & net=$!
exec 4<"$work/in"
if [ -n "${9-}" ];then
    . ./test/listen-port.sh
    if [ -n "${UTP_TEST_ROOT-}" ];then test_utp_port "$net" "$9"
    else test_listen_port "$net" "$9";fi
    read -r port <"$9"
fi
. ./lib/peer/wire.sh
peer_read 68 "$work/hello" || exit 1
if [ "$mode" = wrong-hash ]; then
    dd if="$work/hello" bs=1 count=28 2>/dev/null >&3
    printf '00000000000000000000' >&3
    dd if="$work/hello" bs=1 skip=48 2>/dev/null >&3
    exit 0
fi
cat "$work/hello" >&3
# Two pieces: the first peer advertises piece zero, the second piece one.
case $subset in
    first) printf '\000\000\000\002\005\200' >&3 ;;
    last) printf '\000\000\000\002\005\100' >&3 ;;
    both) printf '\000\000\000\002\005\300' >&3 ;;
esac
printf '\000\000\000\001\001' >&3
while peer_read 4 "$work/length"; do
    length=$(peer_number "$work/length")
    [ "$length" -le 16384 ] || exit 1
    [ "$length" -gt 0 ] || continue
    peer_read "$length" "$work/message" || exit 1
    type=$(od -An -N1 -tu1 "$work/message" | tr -d ' ')
    [ "$type" -eq 6 ] || continue
    [ "$length" -eq 13 ] || exit 1
    set -- $(od -An -v -tu1 "$work/message" | awk '
        {for(i=1;i<=NF;i++) b[++n]=$i}
        END {for(i=2;i<=13;i++) {v=v*256+b[i]; if((i-1)%4==0) {printf "%.0f ",v;v=0}}}')
    index=$1; offset=$2; size=$3
    if [ -n "$barrier" ];then
        printf '%s %s\n' "$index" "$offset" >> "$barrier/$port"
        tries=0
        while :;do
            set -- "$barrier"/*
            [ "$#" -lt 2 ] || break
            tries=$((tries+1));[ "$tries" -lt 500 ] || exit 1;sleep .01
        done
    fi
    [ "$mode" != stall ] || continue
    [ "$size" -gt 0 ] && [ "$size" -le 16384 ] || exit 1
    case $subset:$index in first:0|last:1|both:0|both:1) ;; *) exit 1 ;; esac
    response_index=$index
    [ "$mode" != wrong-index ] || response_index=$((index+1))
    awk -v piece_index="$response_index" -v offset="$offset" -v size="$size" '
        function number(n,i,b) {
            for(i=3;i>=0;i--) {b[i]=n%256;n=int(n/256)}
            for(i=0;i<4;i++) printf "%c",b[i]
        }
        BEGIN { number(size+9); printf "%c",7; number(piece_index); number(offset) }
    ' >&3
    dd if="$payload" bs=1 skip="$((index*piece_length+offset))" count="$size" 2>/dev/null > "$work/block"
    if [ "$mode" = corrupt ]; then printf X | dd of="$work/block" bs=1 count=1 conv=notrunc 2>/dev/null; fi
    cat "$work/block" >&3
 done
