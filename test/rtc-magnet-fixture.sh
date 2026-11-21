set -eu
project=$PWD;LIB_DIR=$project/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$project/test/rtc-ws
export LIB_DIR WS_ROOT TEST_WS_ROOT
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
mkdir "$base/runtime" "$base/tracker" "$base/answerer" "$base/seed" "$base/seed/peers" "$base/cli-tmp"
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
mkfifo "$base/tracker/in" "$base/tracker/out";exec 9<>"$base/tracker/in"
nc -l 127.0.0.1 0 <"$base/tracker/in" >"$base/tracker/out" 9>&- &server=$!
"$peer_shell" "$TEST_WS_ROOT/metadata-tracker.sh" "$base/tracker" <"$base/tracker/out" >"$base/tracker/in" 9>&- 2>"$base/tracker/error" &handler=$!
test_listen_port "$server" "$base/tracker/port";read -r port <"$base/tracker/port"
seed_root=$base/seed
printf hi >"$seed_root/payload"
{
    printf 'd6:lengthi2e4:name4:tiny7:padding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf '12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$seed_root/payload"
    printf '7:privatei1ee'
} >"$seed_root/info"
openssl dgst -sha1 -binary "$seed_root/info" >"$seed_root/info-sha"
printf abcdefghijklmnopqrst >"$seed_root/peer-id"
printf '16\n' >"$seed_root/piece-length";printf '2\n' >"$seed_root/total"
printf '1\n' >"$seed_root/private";printf '0\n' >"$seed_root/now"
openssl dgst -sha1 "$seed_root/payload" | sed 's/.*= //' >"$seed_root/hashes"
hash=$(od -An -v -tx1 "$seed_root/info-sha" | tr -d ' \n')
uri="magnet:?xt=urn:btih:$hash&tr=ws%3A%2F%2F127.0.0.1%3A$port%2Fannounce"
