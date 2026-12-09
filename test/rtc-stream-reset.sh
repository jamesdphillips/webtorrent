set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=${RTC_STREAM_RUNTIME-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/core/children.sh"
. ./test/rtc-channel-pair.sh
work=$(mktemp -d /tmp/webtorrent-stream-reset.XXXXXXXX)
left=;right=;adapter=;sink=;paused=
clean() {
    result=$?;trap '' INT HUP TERM
    [ -z "$paused" ] || kill -CONT "$paused" 2>/dev/null || :
    stop_children "$adapter" "$sink" "$left" "$right"
    exec 3>&-
    if [ "$result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'Stream reset files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
. ./test/rtc-stream-wait.sh

close_mode=${2-reset};case $close_mode in reset|association|local|empty) ;;*) exit 2;;esac
CHANNEL_INTERLEAVING=${1-yes}
case $CHANNEL_INTERLEAVING in yes) expected=1;;no) expected=0;;*) exit 2;;esac
export CHANNEL_INTERLEAVING
reset_expected=1;[ "${CHANNEL_STREAM_RESET-yes}" != no ]||reset_expected=0
build_datagram "$work/clock"
peer_shell=${RTC_METADATA_SHELL-dash};export peer_shell
: >"$work/empty"
awk 'BEGIN{for(i=0;i<4096;i++)printf "%c",i%256}' >"$work/payload"
hex=$(od -An -v -tx1 "$work/payload" | tr -d ' \n')
for side in a b;do
    mkdir "$work/$side"
    printf '0\n' >"$work/$side/offset";printf '0\n' >"$work/$side/request"
    printf '1\n' >"$work/$side/notice"
done
CHANNEL_ASSOC_MODE=active CHANNEL_DTLS_CLIENT=yes "$peer_shell" test/rtc-channel-peer.sh \
    "$work/a" "$work/clock" "$$" >"$work/a.log" 2>&1 &left=$!
CHANNEL_ASSOC_MODE=passive CHANNEL_DTLS_CLIENT=no "$peer_shell" test/rtc-channel-peer.sh \
    "$work/b" "$work/clock" "$$" >"$work/b.log" 2>&1 &right=$!
deadline=$(($(transport_now "$work/clock")+180000))
pair_wait_file "$work/a/actors";pair_wait_file "$work/b/actors"
pair_state a ESTABLISHED;pair_state b ESTABLISHED
stream_metrics_snapshot "$work/a/app.metrics"
awk -v reset="$reset_expected" -v mode="$expected" 'NF==26&&$21==reset&&$26==mode{ok=1}END{exit !ok}' "$work/metrics"
mkfifo "$work/application.in" "$work/application.out"
exec 3<>"$work/application.in"
cat "$work/application.out" >"$work/received" 3>&- &sink=$!
"$peer_shell" "$ICE_ROOT/channel-stream.sh" "$work/a" 1 accept "$left" \
    <"$work/application.in" >"$work/application.out" 3>&- 2>"$work/adapter.log" &adapter=$!
stream_wait_file "$work/a/stream/ready"
if [ "$close_mode" = empty ];then . ./test/rtc-stream-close-empty.sh;exit 0;fi
pair_command b open 1 - -
pair_notice b OPEN "$work/empty" 1
stream_wait_file "$work/a/stream/open"
if [ "$close_mode" = local ];then . ./test/rtc-stream-close-local.sh;exit 0;fi
paused=$(sed -n '2p' "$work/a/stream/actors");kill -STOP "$paused"
pair_command b send 1 53 "$hex"
if [ "$close_mode" = reset ];then
    pair_command b close 1;pair_notice b CLOSE "$work/empty" 1
else pair_command b shutdown;fi
stream_wait_file "$work/a/stream/delivery"
if [ "$close_mode" = reset ];then
    pair_wait_file "$work/a/messages/2.ready"
    awk '$2=="CLOSE"&&$3==1{ok=1}END{exit !ok}' "$work/a/messages/2.meta"
fi
[ ! -f "$work/a/stream/channel-closed" ] && [ ! -f "$work/a/stream/shutdown-requested" ]
: >"$work/output-held-before-close"
kill -CONT "$paused";paused=
stream_wait_file "$work/a/stream/shutdown-complete"

pair_state a CLOSED;pair_state b CLOSED
: >"$work/a/stream/stop";wait "$adapter";adapter=
wait "$sink";sink=
cmp "$work/payload" "$work/received"
[ "$(cat "$work/a/stream-input.status")" -eq 143 ]
awk '$1==0{ok=1}END{exit !ok}' "$work/a/stream.status"
[ -f "$work/a/stream/remote-eof" ] && [ ! -f "$work/a/stream/input-abandoned" ]
while read -r actor;do ! kill -0 "$actor" 2>/dev/null;done <"$work/a/stream/actors"
for side in a b;do : >"$work/$side/stop";done
wait "$left";left=;wait "$right";right=
printf 'PASS: %s stream %s close, binary output, blocked input EOF and SCTP shutdown (I-DATA %s)\n' "$peer_shell" "$close_mode" "$expected"
