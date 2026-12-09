set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)
[ "$#" = 1 ]&&[ -f "$here/prepared-ready" ]||exit 2
case $1 in v4-dash) peer_shell=dash;family=4;;v6-system) peer_shell=/bin/sh;family=6;;*) exit 2;;esac
peer_shell=$(command -v "$peer_shell")
case $peer_shell in /*) ;;*) exit 2;;esac
root=$here/$1
[ -f "$here/LOCAL-RTC-APPROVED" ]||{ printf 'Local Safari/RTC/mDNS approval required.\n' >&2;exit 1; }
[ ! -e "$root/owner-pid" ]||exit 1
"$here/verify-source"
LIB_DIR=$here/project/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$here;SAFARI_TORRENT_ROOT=$here
export LIB_DIR WS_ROOT TEST_WS_ROOT SAFARI_TORRENT_ROOT peer_shell
[ -r "$LIB_DIR/rtc/pool.sh" ]
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$here/listen-port.sh"
cli=;tracker=;observer=;guard=
clean(){
 result=$?;trap '' HUP INT TERM USR2
 stop_children "$guard" "$observer" "$cli" "$tracker"
 printf '%s\n' "$result" >"$root/wrapper.status"
}
trap clean 0
trap 'exit 143' HUP INT TERM
trap 'exit 124' USR2
printf '%s\n' "$$" >"$root/owner-pid"
mkdir "$root/tracker" "$root/cli-tmp"
build_datagram "$root/tracker/clock"
"$root/tracker/clock" resolve 127.0.0.1 0 >"$root/tracker/bind"
"$root/tracker/clock" listen bind "$peer_shell" "$here/tracker-listener" "$root/tracker" \
 <"$root/tracker/bind" >"$root/tracker.log" 2>&1 &tracker=$!
port=$(test_wait_port "$tracker" "$root/tracker/port")
read -r hash <"$here/info.sha1"
uri=magnet:?xt=urn:btih:$hash\&tr=ws%3A%2F%2F127.0.0.1%3A$port%2Fannounce
printf '%s\n' "$uri" >"$root/magnet"
unset CHANNEL_STREAM_RESET CHANNEL_INTERLEAVING CHANNEL_LOCAL_PORT CHANNEL_PEER_PORT BROWSER_DTLS_BINARY ICE_ROOT
BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=;BROWSER_ICE_TCP=no;BROWSER_FAMILY=$family
WEBTORRENT_DHT=no;ICE_PEER_SHELL=$peer_shell
export BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG BROWSER_ICE_TCP BROWSER_FAMILY WEBTORRENT_DHT ICE_PEER_SHELL
"$peer_shell" "$here/observe" "$root" "$$" >"$root/observe.log" 2>&1 &observer=$!
(
 trap - 0
 nap=;trap 'stop_children "$nap"' 0;trap 'exit 143' HUP INT TERM
 sleep 600 &nap=$!;wait "$nap"||exit
 kill -USR2 "$$"
) &guard=$!
TMPDIR=$root/cli-tmp "$peer_shell" "$here/project/bin/webtorrent" "$uri" --out "$root/out" \
 >"$root/cli.out" 2>"$root/cli.err" &cli=$!
result=0;wait "$cli"||result=$?;cli=;printf '%s\n' "$result" >"$root/cli.status"
[ "$result" = 0 ]||exit "$result"
wait "$observer";observer=
wait "$tracker";tracker=
cmp "$here/payload.bin" "$root/out/tiny";[ ! -s "$root/cli.out" ]
[ -f "$root/tracker/complete" ]
for phase in 1 2;do
 [ "$(cat "$root/tracker/$phase/client-owner.status")" = 0 ]
 [ -f "$root/tracker/$phase/client-shutdown-complete" ]
 awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$root/tracker/$phase/client-channel.stats"
 awk '$1==0&&$21==1&&$22==1&&$23==0&&$24==0&&$25==0{ok=1}END{exit !ok}' "$root/tracker/$phase/client-app.metrics"
done
"$here/verify-source"
printf 'PASS: actual CLI magnet metadata and40000-byte download from independent Safari seeder\n'
