set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=${RTC_LIMIT_RUNTIME-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/core/children.sh"
. ./test/rtc-channel-pair.sh
work=$(mktemp -d /tmp/webtorrent-message-limit.XXXXXXXX)
left=;right=
clean() {
    result=$?;trap '' INT HUP TERM
    stop_children "$left" "$right"
    if [ "$result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'Message limit files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
CHANNEL_INTERLEAVING=${1-yes};export CHANNEL_INTERLEAVING
case $CHANNEL_INTERLEAVING in yes|no) ;;*) exit 2;;esac
build_datagram "$work/clock"
peer_shell=${RTC_METADATA_SHELL-dash};export peer_shell
: >"$work/empty"
for side in a b;do
    mkdir "$work/$side"
    printf '0\n' >"$work/$side/offset";printf '0\n' >"$work/$side/request"
    printf '1\n' >"$work/$side/notice"
done
limit_port=${RTC_LIMIT_PORT-6001};printf '%s 512\n' "$limit_port" >"$work/a/sctp";printf '5000 1024\n' >"$work/b/sctp"
CHANNEL_ASSOC_MODE=active CHANNEL_DTLS_CLIENT=yes "$peer_shell" test/rtc-channel-peer.sh \
    "$work/a" "$work/clock" "$$" >"$work/a.log" 2>&1 &left=$!
CHANNEL_ASSOC_MODE=passive CHANNEL_DTLS_CLIENT=no CHANNEL_LOCAL_PORT=$limit_port "$peer_shell" test/rtc-channel-peer.sh \
    "$work/b" "$work/clock" "$$" >"$work/b.log" 2>&1 &right=$!
deadline=$(($(transport_now "$work/clock")+180000))
pair_wait_file "$work/a/actors";pair_wait_file "$work/b/actors"
dest=$(od -An -j6 -N2 -tu1 "$work/a/wire" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
[ "$dest" -eq "$limit_port" ] || { printf 'FAIL: configured peer port ignored\n' >&2;exit 1; }
pair_state a ESTABLISHED;pair_state b ESTABLISHED
pair_command a open 0 - -
pair_notice a OPEN "$work/empty";pair_notice b OPEN "$work/empty"
for limit_side in a b;do
    limit_bytes=512;limit_peer=b;[ "$limit_side" != b ] || { limit_bytes=1024;limit_peer=a; }
    awk -v n="$limit_bytes" 'BEGIN{for(i=0;i<n;i++)printf "%c",i%256}' >"$work/payload"
    limit_hex=$(od -An -v -tx1 "$work/payload" | tr -d ' \n')
    pair_reject "$limit_side" send 0 53 "${limit_hex}00"
    pair_command "$limit_side" send 0 53 "$limit_hex"
    pair_notice "$limit_peer" MESSAGE "$work/payload"
done
. ./test/rtc-limit-cases.sh
label=$(awk 'BEGIN{for(i=0;i<501;i++)printf "78"}')
pair_reject a open 2 "$label" -
for side in a b;do
    until awk '$1==1&&$2==0&&$8==0{ok=1}END{exit !ok}' "$work/$side/app.metrics";do pair_pump;done
done
pair_command a send 0 53 -
pair_notice b MESSAGE "$work/empty"
pair_command a shutdown
pair_state a CLOSED;pair_state b CLOSED
for side in a b;do : >"$work/$side/stop";done
wait "$left";left=;wait "$right";right=
printf 'PASS: %s binds peer SCTP port, enforces asymmetric message caps and DCEP bound, preserves exact/empty payloads (%s interleaving)\n' "$peer_shell" "$CHANNEL_INTERLEAVING"
"$peer_shell" test/rtc-stream-limit.sh "$CHANNEL_INTERLEAVING"
