# Concurrent CLI seeding and verified download checks.
set -eu
LC_ALL=C;export LC_ALL
project=${RTC_PROJECT-$(pwd)};cd "$project"
RTC_SEED_TEST_DIR=${RTC_SEED_TEST_DIR-$(cd "$(dirname "$0")"&&pwd)}
LIB_DIR=$project/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$project/test/rtc-ws;PROJECT_TEST_ROOT=$project/test
peer_shell=${RTC_SEED_TEST_SHELL-dash}
peer_shell=$(command -v "$peer_shell");case $peer_shell in /*) ;;*) exit 2;;esac
export LIB_DIR WS_ROOT TEST_WS_ROOT PROJECT_TEST_ROOT RTC_SEED_TEST_DIR peer_shell
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$PROJECT_TEST_ROOT/listen-port.sh"
base=$(mktemp -d /private/tmp/webtorrent-cli-seed.XXXXXXXX)
tracker=;seeder=;clients=;guard=;observer=
clean(){
 result=$?;trap '' HUP INT TERM USR2
 stop_children "$guard" $clients "$seeder" "$tracker" "$observer"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$base"
 else printf 'CLI RTC seed files: %s\n' "$base" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
trap 'exit 124' USR2
RTC_SEED_CLIENTS=${RTC_SEED_CLIENTS-2};case $RTC_SEED_CLIENTS in 1|2) ;;*) exit 2;;esac
export RTC_SEED_CLIENTS
mkdir "$base/tracker" "$base/runtime" "$base/seed" "$base/seed-tmp"
for index in 1 2;do
 [ "$index" -le "$RTC_SEED_CLIENTS" ]||break
 mkdir "$base/client$index-tmp"
done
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
. "$RTC_SEED_TEST_DIR/payload.sh"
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
for index in 1 2;do
 [ "$index" -le "$RTC_SEED_CLIENTS" ]||break
 TMPDIR=$base/client$index-tmp "$peer_shell" bin/webtorrent "$base/file.torrent" --out "$base/out$index" >"$base/client$index.out" 2>"$base/client$index.err" &clients="$clients $!"
done
for child in $clients;do wait "$child";done
clients=
for index in 1 2;do
 [ "$index" -le "$RTC_SEED_CLIENTS" ]||break
 cmp "$base/payload" "$base/out$index/tiny"
 [ ! -s "$base/client$index.out" ]
done
[ "$RTC_SEED_CLIENTS" != 2 ]||[ -f "$base/concurrent-workers" ]
set -- "$base/seed-tmp/"webtorrent-info.*
[ "$#" -eq 1 ]&&[ -d "$1" ]
limit=$(($(transport_now "$base/tracker/clock")+5000))
until [ "$(cat "$1/uploaded")" = "$((40000*RTC_SEED_CLIENTS))" ];do
 [ "$(transport_now "$base/tracker/clock")" -lt "$limit" ];sleep .025
done
cp "$1/uploaded" "$base/seed-uploaded"
[ ! -s "$base/seed.out" ]
kill -TERM "$seeder";seed_result=0;wait "$seeder"||seed_result=$?;seeder=
case $seed_result in 0|143) ;;*) exit 1;;esac
wait "$tracker";tracker=
[ -f "$base/tracker/complete" ]
for role in "$base/tracker/"*/;do
 [ -f "$role/stopped" ]&&[ -f "$role/closed" ]
done
printf 'PASS: one CLI WebRTC seed serves %s verified40000-byte downloads and exact upload sum\n' "$RTC_SEED_CLIENTS"
[ "$RTC_SEED_CLIENTS" != 2 ]||printf 'PASS: two WebRTC seed workers overlap for the same seed snapshot\n'
