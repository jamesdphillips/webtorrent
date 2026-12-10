set -eu
project=$PWD;LIB_DIR=$project/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$project/test/rtc-ws
PROJECT_TEST_ROOT=$project/test;export LIB_DIR WS_ROOT TEST_WS_ROOT PROJECT_TEST_ROOT
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$project/test/listen-port.sh"
. "$PROJECT_TEST_ROOT/rtc-record-snapshot.sh"
base=$(mktemp -d /tmp/webtorrent-rtc-magnet.XXXXXXXX)
server=;handler=;client=;answerer=;seeder=;observer=;identity_relay=;turn_jobs=
clean(){
    result=$?;trap '' INT HUP TERM
    if [ "$result" -ne 0 ];then
        . "$project/test/rtc-failure-snapshot.sh"
        [ -z "${contact-}" ]||rtc_failure_snapshot "$contact" "$base/client-failure"||:
        [ -z "${answer-}" ]||rtc_failure_snapshot "$answer" "$base/peer-failure"||:
    fi
    stop_children "$observer" "$client" "$seeder" "$answerer" "$identity_relay" "$handler" "$server" $turn_jobs
    exec 9>&-
    if [ "$result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$base"
    else printf 'RTC magnet files: %s\n' "$base" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
mkdir "$base/runtime" "$base/tracker" "$base/seed" "$base/seed/peers" "$base/cli-tmp"
for file in "$LIB_DIR/rtc/"*.sh "$LIB_DIR/rtc/"*.awk;do ln -s "$file" "$base/runtime/${file##*/}";done
rm "$base/runtime/browser-local.sh"
cp "$project/test/rtc-loopback-local.sh" "$base/runtime/browser-local.sh"
if [ "${RTC_ICE_TCP-no}" = yes ];then cp "$project/test/rtc-tcp-local.sh" "$base/runtime/browser-local.sh";fi
if [ "${RTC_ICE_MIXED-no}" = yes ];then cp "$project/test/rtc-mixed-local.sh" "$base/runtime/browser-local.sh";fi
if [ -n "${RTC_MAX_MESSAGE-}" ];then
    case $RTC_MAX_MESSAGE in *[!0-9]*) exit 2;;esac
    rm "$base/runtime/browser-description.sh"
    awk -v size="$RTC_MAX_MESSAGE" '{sub(/^a=max-message-size:65536$/,"a=max-message-size:"size);print}' \
        "$LIB_DIR/rtc/browser-description.sh" >"$base/runtime/browser-description.sh"
fi
ICE_ROOT=$base/runtime;export ICE_ROOT
BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=;WEBTORRENT_DHT=no
export BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG WEBTORRENT_DHT
build_datagram "$base/clock"
peer_shell=${RTC_METADATA_SHELL-dash}
wait_file(){
    deadline=$(($(transport_now "$base/clock")+300000))
    until [ -f "$1" ];do
        kill -0 "$2" 2>/dev/null || { [ -f "$1" ] && return 0;return 1; }
        [ "$(transport_now "$base/clock")" -lt "$deadline" ] || return 1;sleep .05
    done
}
rtc_snapshot_pump() {
 for snapshot_owner in "${client-}" "${answerer-}";do
  [ -n "$snapshot_owner" ]&&kill -0 "$snapshot_owner" 2>/dev/null||return 1
 done
 snapshot_now=$(transport_now "$base/clock")||return 1
 [ "$snapshot_now" -lt "$deadline" ]||return 1
 sleep .05||return 1
}
if [ "${RTC_TURN-no}" = yes ];then . "$project/test/rtc-turn-fixture.sh";rtc_turn_fixture;fi
RTC_TRACKER_PHASES=1
[ "$rtc_action" != download ] || RTC_TRACKER_PHASES=2
export RTC_TRACKER_PHASES
ln "$base/clock" "$base/tracker/clock"
"$base/clock" resolve 127.0.0.1 0 >"$base/tracker/bind"
"$base/clock" listen bind /bin/sh "$TEST_WS_ROOT/listener.sh" "$base/tracker" \
    <"$base/tracker/bind" >"$base/tracker/listener.log" 2>"$base/tracker/error" &server=$!
port=$(test_wait_port "$server" "$base/tracker/port")
seed_root=$base/seed
case $rtc_format in
    v1) . "$project/test/rtc-magnet-v1.sh" ;;
    *) . "$project/test/rtc-magnet-tree.sh" ;;
esac
printf abcdefghijklmnopqrst >"$seed_root/peer-id"
printf '32768\n' >"$seed_root/piece-length";printf '40000\n' >"$seed_root/total"
printf '1\n' >"$seed_root/private";printf '0\n' >"$seed_root/now"
hash=$(od -An -v -tx1 "$seed_root/info-sha" | tr -d ' \n')
hash=${expected_hash-$hash}
topics=${topics-xt=urn:btih:$hash}
uri="magnet:?$topics&tr=ws%3A%2F%2F127.0.0.1%3A$port%2Fannounce"
