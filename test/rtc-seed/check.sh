# Real CLI seed/download through one owned loopback WebSocket tracker.
set -eu
LC_ALL=C;export LC_ALL
project=${RTC_PROJECT-$(pwd)};cd "$project"
RTC_SEED_TEST_DIR=${RTC_SEED_TEST_DIR-$(cd "$(dirname "$0")"&&pwd)}
LIB_DIR=$project/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$project/test/rtc-ws;PROJECT_TEST_ROOT=$project/test
peer_shell=${RTC_SEED_TEST_SHELL-dash}
peer_shell=$(command -v "$peer_shell");case $peer_shell in /*) ;;*) exit 2;;esac
export LIB_DIR WS_ROOT TEST_WS_ROOT PROJECT_TEST_ROOT RTC_SEED_TEST_DIR peer_shell
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$PROJECT_TEST_ROOT/listen-port.sh"
base=$(mktemp -d /private/tmp/webtorrent-cli-seed.XXXXXXXX)
tracker=;seeder=;client=;guard=;observer=
clean(){
 result=$?;trap '' HUP INT TERM USR2
 stop_children "$guard" "$client" "$seeder" "$tracker" "$observer"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$base"
 else printf 'CLI RTC seed files: %s\n' "$base" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
trap 'exit 124' USR2
mkdir "$base/tracker" "$base/runtime" "$base/seed" "$base/seed-tmp" "$base/client-tmp"
for file in "$LIB_DIR/rtc/"*.sh "$LIB_DIR/rtc/"*.awk;do ln -s "$file" "$base/runtime/${file##*/}";done
rm "$base/runtime/browser-local.sh"
cp "$PROJECT_TEST_ROOT/rtc-loopback-local.sh" "$base/runtime/browser-local.sh"
ICE_ROOT=$base/runtime;BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=;WEBTORRENT_DHT=no
ICE_PEER_SHELL=$peer_shell
export ICE_ROOT BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG WEBTORRENT_DHT ICE_PEER_SHELL
build_datagram "$base/tracker/clock"
"$base/tracker/clock" resolve 127.0.0.1 0 >"$base/tracker/bind"
"$base/tracker/clock" listen bind "$peer_shell" "$RTC_SEED_TEST_DIR/listener.sh" "$base/tracker" <"$base/tracker/bind" >"$base/tracker.log" 2>&1 &tracker=$!
port=$(test_wait_port "$tracker" "$base/tracker/port")
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' >"$base/payload"
cp "$base/payload" "$base/seed/tiny"
{
 printf 'd6:lengthi40000e4:name4:tiny12:piece lengthi20000e6:pieces40:'
 dd if="$base/payload" bs=20000 count=1 2>/dev/null|openssl dgst -sha1 -binary
 dd if="$base/payload" bs=20000 skip=1 count=1 2>/dev/null|openssl dgst -sha1 -binary
 printf e
} >"$base/info"
url=ws://127.0.0.1:$port/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url";cat "$base/info";printf e; } >"$base/file.torrent"
(
 trap - 0
 nap=;trap 'stop_children "$nap"' 0;trap 'exit 143' HUP INT TERM
 sleep 300 &nap=$!;wait "$nap"||exit
 kill -USR2 "$$"
) &guard=$!
"$peer_shell" "$RTC_SEED_TEST_DIR/observe.sh" "$base" "$$" >"$base/observe.log" 2>&1 &observer=$!
seed_port=$((42000+$$%10000))
TMPDIR=$base/seed-tmp "$peer_shell" bin/webtorrent seed "$base/file.torrent" --out "$base/seed" --port "$seed_port" >"$base/seed.out" 2>"$base/seed.err" &seeder=$!
spins=0
until [ -f "$base/tracker/seed/started.json" ];do kill -0 "$seeder";kill -0 "$tracker";spins=$((spins+1));[ "$spins" -lt 1500 ];sleep .02;done
TMPDIR=$base/client-tmp "$peer_shell" bin/webtorrent "$base/file.torrent" --out "$base/out" >"$base/client.out" 2>"$base/client.err" &client=$!
wait "$client";client=
cmp "$base/payload" "$base/out/tiny"
[ ! -s "$base/client.out" ]
kill -TERM "$seeder";seed_result=0;wait "$seeder"||seed_result=$?;seeder=
case $seed_result in 0|143) ;;*) exit 1;;esac
wait "$tracker";tracker=
[ -f "$base/tracker/complete" ]
printf 'PASS: CLI seed routes local WebRTC offers/answers and serves40000 verified bytes to a CLI download\n'
