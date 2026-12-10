set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/core/children.sh"
. ./test/rtc-channel-pair.sh
work=$(mktemp -d /tmp/webtorrent-rtc-reset.XXXXXXXX)
left=;right=
clean() {
    result=$?;trap '' INT HUP TERM
    stop_children "$left" "$right"
    if [ "$result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'Reset pair files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
CHANNEL_INTERLEAVING=${1-yes}
case $CHANNEL_INTERLEAVING in yes) expected=1;;no) expected=0;;*) exit 2;;esac
export CHANNEL_INTERLEAVING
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
for side in a b;do
    pair_record_snapshot "$work/$side/app.metrics" "$work/metrics" 26
    awk -v mode="$expected" '$21==1&&$26==mode{ok=1}END{exit !ok}' "$work/metrics"
done
pair_command a open 0 - -
pair_notice a OPEN "$work/empty";pair_notice b OPEN "$work/empty"
pair_send_close a
pair_notice b MESSAGE "$work/payload"
pair_notice a CLOSE "$work/empty";pair_notice b CLOSE "$work/empty"
pair_command a open 0 - -
pair_notice a OPEN "$work/empty";pair_notice b OPEN "$work/empty"
pair_send_close b
pair_notice a MESSAGE "$work/payload"
pair_notice a CLOSE "$work/empty";pair_notice b CLOSE "$work/empty"
for side in a b;do
    until awk '$1==0&&$2==0&&$4==0&&$6==0&&$8==0&&$22==2&&$23==0&&$24==0&&$25==0{ok=1}END{exit !ok}' "$work/$side/app.metrics";do pair_pump;done
done
pair_command a shutdown
pair_state a CLOSED;pair_state b CLOSED
for side in a b;do : >"$work/$side/stop";done
wait "$left";left=;wait "$right";right=
for side in a b;do
    [ "$(cat "$work/$side/owner.status")" -eq 0 ]
    while read -r actor;do ! kill -0 "$actor" 2>/dev/null;done <"$work/$side/actors"
done
printf 'PASS: %s live SCTP reactors, reset drains, SID reuse, reverse binary transfer, empty queues and shutdown (I-DATA %s)\n' "$peer_shell" "$expected"
