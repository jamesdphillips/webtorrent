set -eu
here=$(CDPATH= cd -P -- "$(dirname -- "$0")"&&pwd)
[ "$#" = 1 ]&&[ -f "$here/prepared-ready" ]||exit 2
case $1 in v4-dash) peer_shell=dash;family=4;;v6-system) peer_shell=/bin/sh;family=6;;*) exit 2;;esac
peer_shell=$(command -v "$peer_shell");case $peer_shell in /*) ;;*) exit 2;;esac
root=$here/$1
[ -f "$here/LOCAL-RTC-APPROVED" ]||{ printf 'Local Safari/RTC/mDNS approval required.\n' >&2;exit 1; }
[ ! -e "$root/owner-pid" ]||exit 1
"$here/verify-source"
LIB_DIR=$here/project/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$here;SAFARI_LEECHER_ROOT=$here
export LIB_DIR WS_ROOT TEST_WS_ROOT SAFARI_LEECHER_ROOT peer_shell
[ -r "$LIB_DIR/rtc/seed-manager.sh" ]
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
mkdir "$root/tracker" "$root/seed-tmp" "$root/seed"
cp "$here/payload.bin" "$root/seed/tiny"
build_datagram "$root/tracker/clock"
"$root/tracker/clock" resolve 127.0.0.1 0 >"$root/tracker/bind"
"$root/tracker/clock" listen bind "$peer_shell" "$here/tracker-listener" "$root/tracker" \
 <"$root/tracker/bind" >"$root/tracker.log" 2>&1 &tracker=$!
port=$(test_wait_port "$tracker" "$root/tracker/port")
announce=ws://127.0.0.1:$port/announce
{ printf 'd8:announce%s:%s4:info' "${#announce}" "$announce";cat "$here/info.bin";printf e; } >"$root/file.torrent"
unset CHANNEL_STREAM_RESET CHANNEL_INTERLEAVING CHANNEL_LOCAL_PORT CHANNEL_PEER_PORT BROWSER_DTLS_BINARY ICE_ROOT
BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=;BROWSER_ICE_TCP=no;BROWSER_FAMILY=$family
WEBTORRENT_DHT=no;ICE_PEER_SHELL=$peer_shell
export BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG BROWSER_ICE_TCP BROWSER_FAMILY WEBTORRENT_DHT ICE_PEER_SHELL
"$peer_shell" "$here/observe" "$root" "$$" >"$root/observe.log" 2>&1 &observer=$!
(
 trap - 0
 nap=;trap 'stop_children "$nap"' 0;trap 'exit 143' HUP INT TERM
 sleep 600 &nap=$!;wait "$nap"||exit;kill -USR2 "$$"
) &guard=$!
seed_port=$((42000+$$%10000))
TMPDIR=$root/seed-tmp "$peer_shell" "$here/project/bin/webtorrent" seed "$root/file.torrent" --out "$root/seed" --port "$seed_port" >"$root/cli.out" 2>"$root/cli.err" &cli=$!
while [ ! -f "$root/native-complete" ]||[ ! -s "$root/browser-proof.json" ];do
 kill -0 "$cli";kill -0 "$tracker";kill -0 "$observer" 2>/dev/null||[ -f "$root/native-complete" ];sleep .05
done
wait "$observer";observer=
jq -e '.opened and .closed and .header and .metadataVerified and .payloadVerified and .closeRequested and .metadataBytes==20129 and .received==40000 and (.metadataParts|sort)==[0,1] and (.pieces|sort)==[0,1] and .buffered==0 and .error==null' "$root/browser-proof.json" >/dev/null
set -- "$root/seed-tmp/"webtorrent-info.*;[ "$#" = 1 ]&&[ -d "$1" ];seed=$1
until [ "$(cat "$seed/uploaded")" = 40000 ]&&[ "$(cat "$seed/rtc-seed-trackers/1/progress")" = '0 0 40000' ];do kill -0 "$cli";sleep .05;done
cp "$seed/uploaded" "$root/seed-uploaded"
kill -TERM "$cli";result=0;wait "$cli"||result=$?;cli=
printf '%s\n' "$result" >"$root/cli.status"
case $result in 0|143) ;;*) exit 1;;esac
wait "$tracker";tracker=
[ -f "$root/tracker/complete" ]&&[ ! -s "$root/cli.out" ]
jq -e '.event=="stopped" and .uploaded==40000' "$root/tracker/stopped.json" >/dev/null
"$here/verify-source"
printf 'PASS: Safari magnet metadata and40000-byte verified download from actual CLI seed\n'
