set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=${RTC_HB_RUNTIME-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/core/children.sh"
. ./test/rtc-channel-pair.sh
work=$(mktemp -d /tmp/webtorrent-heartbeat-pair.XXXXXXXX)
left=;right=
clean() {
    result=$?;trap '' INT HUP TERM
    stop_children "$left" "$right"
    if [ "$result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'Heartbeat files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
CHANNEL_INTERLEAVING=${1-yes};export CHANNEL_INTERLEAVING
case $CHANNEL_INTERLEAVING in yes|no) ;;*) exit 2;;esac
build_datagram "$work/clock"
peer_shell=${RTC_METADATA_SHELL-dash};export peer_shell
RTC_CHANNEL_CLOCK=$work/now;export RTC_CHANNEL_CLOCK
heartbeat_now=$(transport_now "$work/clock");printf '%s\n' "$heartbeat_now" >"$work/now"
deadline=$((heartbeat_now+180000))
: >"$work/empty"
for side in a b;do
    mkdir "$work/$side"
    printf '0\n' >"$work/$side/offset";printf '0\n' >"$work/$side/request"
    printf '1\n' >"$work/$side/notice"
done
CHANNEL_ASSOC_MODE=active CHANNEL_DTLS_CLIENT=yes "$peer_shell" test/rtc-channel-peer.sh \
    "$work/a" "$work/clock" "$$" >"$work/a.log" 2>&1 &left=$!
CHANNEL_ASSOC_MODE=passive CHANNEL_DTLS_CLIENT=no "$peer_shell" test/rtc-channel-peer.sh \
    "$work/b" "$work/clock" "$$" >"$work/b.log" 2>&1 &right=$!
pair_wait_file "$work/a/channel.stats";pair_wait_file "$work/b/channel.stats"
pair_state a ESTABLISHED;pair_state b ESTABLISHED
count() { od -An -v -tu1 "$work/$1/wire" | awk -v kind="$2" -f test/rtc-heartbeat-wire.awk; }
advance() {
    heartbeat_now=$((heartbeat_now+$1))
    printf '%s\n' "$heartbeat_now" >"$work/now.next";mv "$work/now.next" "$work/now"
    for target in a b;do
        until [ -f "$work/$target/channel.closed" ] || { [ -f "$work/$target/clock-seen" ] && [ "$(cat "$work/$target/clock-seen")" -eq "$heartbeat_now" ]; };do
            [ "$(transport_now "$work/clock")" -lt "$deadline" ];sleep .01
        done
    done
}
for cycle in 1 2 3 4 5 6 7 8 9 10 11 12;do
    advance 32000
    for target in a b;do
        until [ "$(count "$target" 4)" -ge "$cycle" ] && [ "$(count "$target" 5)" -ge "$cycle" ];do pair_pump;done
        pair_state "$target" ESTABLISHED
    done
    for target in a b;do
        heartbeat_peer=b;[ "$target" != b ] || heartbeat_peer=a
        heartbeat_frames=$(count "$heartbeat_peer" -1)
        until awk -v frames="$heartbeat_frames" '$1>=frames{ok=1}END{exit !ok}' "$work/$target/channel.stats";do pair_pump;done
    done
done
pair_command a open 0 - -
pair_notice a OPEN "$work/empty";pair_notice b OPEN "$work/empty"
printf '\000\377heartbeat' >"$work/payload"
hex=$(od -An -v -tx1 "$work/payload" | tr -d ' \n')
pair_command a send 0 53 "$hex";pair_notice b MESSAGE "$work/payload"
: >"$work/a/hold";: >"$work/b/hold"
for turn in $(awk 'BEGIN{for(i=1;i<=32;i++)print i}');do
    advance 200000
    [ ! -f "$work/a/channel.closed" ] || [ ! -f "$work/b/channel.closed" ] || break
done
result=0;wait "$left" || result=$?;left=;[ "$result" -eq 1 ]
result=0;wait "$right" || result=$?;right=;[ "$result" -eq 1 ]
for target in a b;do
    [ "$(cat "$work/$target/channel.closed")" = 'peer timeout' ]
    awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$work/$target/channel.stats"
    [ "$(count "$target" 6)" -eq 1 ]
done
printf 'PASS: %s heartbeat reactors survive 12 idle rounds, deliver binary bytes, then abort a blackholed peer (%s interleaving)\n' "$peer_shell" "$CHANNEL_INTERLEAVING"
