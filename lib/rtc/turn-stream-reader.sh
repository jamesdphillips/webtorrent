set -eu
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
stream=$1;stream_owner=$2;stream_clock=$3;encoding=${4-native};stream_parser=${5-turn-stream.awk}
case $encoding:$stream_parser in native:turn-stream.awk|raw:turn-stream.awk|native:tcp-frame.awk|packet:tcp-frame.awk) ;;*) exit 1;;esac
case $stream_parser in
    turn-stream.awk) stream_parser=$ICE_ROOT/turn-stream.awk;;
    tcp-frame.awk) stream_parser=$ICE_ROOT/tcp-frame.awk;;
esac
feed= parser= watcher=
clean(){ trap '' HUP INT TERM;stop_children "$watcher" "$feed" "$parser"; }
trap clean 0
trap 'exit 143' HUP INT TERM
read_bytes(){
    dd bs=1 count="$1" <&4 >"$2" 2>/dev/null &read_job=$!
    code=0;wait "$read_job" || code=$?;read_job=
    [ "$code" = 0 ]
}
read_frame(){
    case $encoding in native) header=4;;raw) header=20;;packet) header=2;;esac
    read_bytes "$header" "$stream/rx/header" || return 2
    count=$(wc -c <"$stream/rx/header") || return 2
    [ "$count" -ne 0 ] || return 1
    [ "$count" -eq "$header" ] || return 2
    if [ "$encoding" != native ];then
        skip=0;[ "$encoding" != raw ] || skip=2
        set -- $(od -An -j"$skip" -N2 -tu1 "$stream/rx/header")
        count=$(($1*256+$2))
        [ "$encoding" != raw ] || [ "$((count%4))" = 0 ] || return 2
    else
        set -- $(od -An -v -tu1 "$stream/rx/header")
        count=$(($1+256*$2+65536*$3+16777216*$4))
        [ "$count" -ne 0 ] || return 1
        [ "$count" -le 4096 ] || return 2
    fi
    read_bytes "$count" "$stream/rx/body" || return 2
    [ "$(wc -c <"$stream/rx/body")" -eq "$count" ] || return 2
    if [ "$encoding" != native ];then cat "$stream/rx/header" "$stream/rx/body" >"$stream/rx/payload"
    else mv "$stream/rx/body" "$stream/rx/payload";fi
}
stream_feed(){
    exec 9>&-;read_job=
    trap 'stop_children "$read_job"' 0
    trap 'exit 143' HUP INT TERM
    if [ "$encoding" = native ];then
        read_bytes 4 "$stream/hello" || return 1
        [ "$(od -An -v -tx1 "$stream/hello" | tr -d ' \n')" = ffffffff ] || return 1
    fi
    : >"$stream/ready"
    while :;do
        code=0;read_frame || code=$?
        case $code in 1) break;;0) ;;*) return 1;;esac
        printf 'time %s\n' "$(transport_now "$stream_clock")"
        od -An -v -tu1 "$stream/rx/payload"
    done
    printf 'end\n'
}
mkfifo "$stream/decimal"
exec 9<>"$stream/decimal" 4<&0
awk -v directory="$stream" -f "$stream_parser" <"$stream/decimal" 4<&- 9>&- &parser=$!
stream_feed <&4 >"$stream/decimal" &feed=$!
exec 4<&- 9>&- 0<&-
watch_parent "$stream_owner" "$$" &watcher=$!
code=0;wait "$feed" || code=$?;feed=
if [ "$code" -ne 0 ];then printf 'native stream\n' >"$stream/failed";exit 1;fi
wait "$parser";parser=
