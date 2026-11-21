set -eu
project=$PWD;LIB_DIR=$project/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$project/test/rtc-ws
PROJECT_TEST_ROOT=$project/test;export LIB_DIR WS_ROOT TEST_WS_ROOT PROJECT_TEST_ROOT
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$project/test/listen-port.sh"
base=$(mktemp -d /tmp/webtorrent-rtc-magnet.XXXXXXXX)
server=;handler=;client=;answerer=;seeder=
clean(){
    result=$?;trap '' INT HUP TERM
    stop_children "$client" "$seeder" "$answerer" "$handler" "$server"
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
RTC_TRACKER_PHASES=1
[ "$rtc_action" != download ] || RTC_TRACKER_PHASES=2
export RTC_TRACKER_PHASES
ln "$base/clock" "$base/tracker/clock"
"$base/clock" resolve 127.0.0.1 0 >"$base/tracker/bind"
"$base/clock" listen bind /bin/sh "$TEST_WS_ROOT/listener.sh" "$base/tracker" \
    <"$base/tracker/bind" >"$base/tracker/listener.log" 2>"$base/tracker/error" &server=$!
port=$(test_wait_port "$server" "$base/tracker/port")
seed_root=$base/seed
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' >"$seed_root/payload"
{
    printf 'd6:lengthi40000e4:name4:tiny7:padding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf '12:piece lengthi32768e6:pieces40:'
    for piece in 0 1;do dd if="$seed_root/payload" bs=32768 skip="$piece" count=1 2>/dev/null | openssl dgst -sha1 -binary;done
    printf '7:privatei1ee'
} >"$seed_root/info"
openssl dgst -sha1 -binary "$seed_root/info" >"$seed_root/info-sha"
printf abcdefghijklmnopqrst >"$seed_root/peer-id"
printf '32768\n' >"$seed_root/piece-length";printf '40000\n' >"$seed_root/total"
printf '1\n' >"$seed_root/private";printf '0\n' >"$seed_root/now"
for piece in 0 1;do dd if="$seed_root/payload" bs=32768 skip="$piece" count=1 2>/dev/null | openssl dgst -sha1 | sed 's/.*= //';done >"$seed_root/hashes"
hash=$(od -An -v -tx1 "$seed_root/info-sha" | tr -d ' \n')
uri="magnet:?xt=urn:btih:$hash&tr=ws%3A%2F%2F127.0.0.1%3A$port%2Fannounce"
