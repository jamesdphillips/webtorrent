set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;WS_ROOT=$LIB_DIR/ws;TEST_WS_ROOT=$PWD/test/rtc-ws;PROJECT_TEST_ROOT=$PWD/test
peer_shell=$(command -v "${WS_STOP_SHELL-dash}");WS_SHELL=$peer_shell
WS_STOP_MODE=${1-TERM};export LIB_DIR WS_ROOT TEST_WS_ROOT PROJECT_TEST_ROOT peer_shell WS_SHELL WS_STOP_MODE
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. test/listen-port.sh
base=$(mktemp -d /private/tmp/webtorrent-ws-stop.XXXXXXXX)
tracker=;session=;active=;guard=
clean(){
 result=$?;trap '' HUP INT TERM USR2
 stop_children "$guard" "$session" "$active" "$tracker"
 printf 'WS stop files: %s\n' "$base"
}
trap clean 0;trap 'exit 143' HUP INT TERM;trap 'exit 124' USR2
mkdir "$base/tracker" "$base/peer"
build_datagram "$base/tracker/clock"
"$base/tracker/clock" resolve 127.0.0.1 0 >"$base/tracker/bind"
"$base/tracker/clock" listen bind "$peer_shell" "$PROJECT_TEST_ROOT/ws-stop-listener.sh" "$base/tracker" <"$base/tracker/bind" >"$base/tracker.log" 2>&1 &tracker=$!
port=$(test_wait_port "$tracker" "$base/tracker/port")
(
 trap - 0
 nap=;trap 'stop_children "$nap"' 0;trap 'exit 143' HUP INT TERM
 sleep 120 &nap=$!;wait "$nap"||exit;kill -USR2 "$$"
) &guard=$!
printf '0 0 40000\n' >"$base/peer/progress"
WT_NATIVE_OFFERS=no "$peer_shell" "$LIB_DIR/ws/peer-session.sh" "$base/peer" \
 0000000000000000000000000000000000000000 1111111111111111111111111111111111111111 0 "$$" "ws://127.0.0.1:$port/announce" >"$base/session.log" 2>&1 &session=$!
limit=$(($(transport_now "$base/tracker/clock")+100000))
until [ -f "$base/tracker/started" ];do kill -0 "$session";[ "$(transport_now "$base/tracker/clock")" -lt "$limit" ];sleep .02;done
if [ "$WS_STOP_MODE" != early ];then
 until [ -f "$base/peer/tracker-ready" ];do kill -0 "$session";sleep .02;done
 contact=$base/peer/peers/1;mkdir "$contact"
 printf 'answer\n' >"$contact/signal-role"
 "$peer_shell" test/ws-stop-active.sh "$contact" "$$" &active=$!
 until [ -f "$contact/actor-ready" ];do kill -0 "$active";sleep .01;done
 read -r state <"$base/peer/ws-root"
 : >"$contact/answered";: >"$state/signal1.ready"
 printf '1\n' >"$state/slot1"
 if [ "$WS_STOP_MODE" = late ]||[ "$WS_STOP_MODE" = late-update ];then
  : >"$base/tracker/disconnect"
  until [ -f "$base/tracker/reconnect-pending" ];do kill -0 "$session";kill -0 "$tracker";sleep .02;done
 fi
fi
started=$(transport_now "$base/tracker/clock")
case $WS_STOP_MODE in marker|noack) : >"$base/peer/stop";;*) kill -TERM "$session";;esac
if [ "$WS_STOP_MODE" = repeat ];then
 until [ -f "$base/tracker/stopped" ];do kill -0 "$session";sleep .01;done
 kill -TERM "$session";kill -TERM "$session"
fi
result=0;wait "$session"||result=$?;session=
elapsed=$(($(transport_now "$base/tracker/clock")-started))
if [ "$WS_STOP_MODE" = early ];then [ "$result" = 143 ]&&[ "$elapsed" -lt 5000 ]
else
 [ "$(cat "$contact/actor-result")" = released ];wait "$active";active=
 if [ "$WS_STOP_MODE" = noack ];then
  [ "$result" = 1 ]&&[ "$elapsed" -ge 10000 ]&&[ "$elapsed" -lt 15000 ]
  printf 'PASS: unchanged10s tracker close deadline (%sms)\n' "$elapsed";exit 0
 fi
 [ "$result" = 0 ]
 case $WS_STOP_MODE in late|late-update) [ "$elapsed" -lt 5000 ];;esac
fi
wait "$tracker";tracker=
printf 'PASS: %s %s strict tracker close, release and cancellation (%sms)\n' "$peer_shell" "$WS_STOP_MODE" "$elapsed"
