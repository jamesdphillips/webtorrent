set -eu
LC_ALL=C;export LC_ALL
. "$LIB_DIR/core/children.sh"
. "$ICE_ROOT/channel-stream-io.sh"
. "$ICE_ROOT/channel-stream-close.sh"
stream_phase() {
    [ "${CHANNEL_STREAM_TRACE-no}" != yes ] || printf '%s\n' "$1" >> "$stream/phases"
}
[ "$#" -eq 4 ]
root=$1;sid=$2;role=$3;broker=$4;stream=$root/stream
stream_limit=4096
if [ -f "$root/sctp" ];then
    read -r ignored stream_limit <"$root/sctp" || exit 1
    [ "$stream_limit" -le 4096 ] || stream_limit=4096
fi
case $sid in ''|*[!0-9]*|??????*) exit 1 ;; esac
[ "$sid" -lt 65535 ]
case $role in open|accept) ;; *) exit 1 ;; esac
mkdir "$stream"
reader=;writer=;watcher=
stream_clean() {
    stream_result=$?;trap '' INT HUP TERM
    stop_children "$watcher" "$reader" "$writer"
    printf '%s %s\n' "$stream_result" "${stream_check-setup}" >"$root/stream.status"
    exec 5>&- 9>&-
}
trap stream_clean 0
trap 'exit 143' INT HUP TERM
mkfifo "$stream/input-credit" "$stream/output-ready"
stream_phase fifos
exec 5<>"$stream/input-credit" 9<>"$stream/output-ready" 6<&0
stream_phase descriptors
channel_stream_input <&6 & reader=$!
stream_phase reader
channel_stream_output & writer=$!
stream_phase writer
exec 6<&- 0<&- 1>&-
stream_phase parent-closed
watch_parent "$$" "$reader" "$writer" & watcher=$!
printf '%s\n' "$reader" "$writer" "$watcher" > "$stream/actors"
stream_phase actors
request=0;serial=1
if [ "$role" = open ];then channel_stream_command open "$sid" 776562746f7272656e74 -;fi
: > "$stream/ready"
stream_phase ready
while [ ! -f "$stream/stop" ];do
    stream_check=broker
    kill -0 "$broker" 2>/dev/null;kill -0 "$watcher"
    stream_check=input
    kill -0 "$reader" 2>/dev/null || [ -f "$stream/input-eof" ] || [ -f "$stream/remote-eof" ]
    stream_check=output
    kill -0 "$writer" 2>/dev/null
    stream_check=delivery
    channel_stream_deliver
    if [ -f "$stream/input" ] && [ -f "$stream/open" ] && [ ! -f "$stream/remote-eof" ];then
        hex=$(od -An -v -tx1 "$stream/input" | tr -d ' \n')
        stream_check=send;status=0;channel_stream_command send "$sid" 53 "$hex" || status=$?
        case $status in
            0) rm "$stream/input";printf '\n' >&5 ;;
            2) : ;;
            *) exit 1 ;;
        esac
    fi
    if [ -f "$stream/input-eof" ] && [ ! -f "$stream/input" ] && awk '$2==0&&$8==0{ok=1}END{exit !ok}' "$root/app.metrics";then : > "$stream/input-drained";fi
    channel_stream_shutdown_tick
    sleep .01
done
