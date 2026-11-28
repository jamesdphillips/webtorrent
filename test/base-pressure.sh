set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=${IDLE_ICE_ROOT-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
work=$(mktemp -d /private/tmp/webtorrent-base-pressure.XXXXXXXX)
worker=;guard=;paused=no
clean(){
 result=$?
 [ "$paused" != yes ]||kill -CONT "$worker" 2>/dev/null||:
 stop_children "$guard" "$worker"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Pressure fixture: %s (exit%s)\n' "$work" "$result";fi
}
trap clean 0
trap 'exit 124' USR2
udp_binary=$work/udp;build_datagram "$udp_binary"
mkdir "$work/peers"
BROWSER_STUN_ENDPOINTS= "${ICE_PEER_SHELL-/bin/sh}" "$ICE_ROOT/base-worker.sh" "$work/peers/1" 127.0.0.1 0 pressure "$$" "$udp_binary" proxy >"$work/worker.log" 2>&1 &worker=$!
(
 trap - 0
 nap=;trap 'stop_children "$nap"' 0;trap 'exit 143' INT HUP TERM
 sleep 10 &nap=$!;wait "$nap"||exit
 kill -USR2 "$$"
) &guard=$!
until [ -f "$work/peers/1/ready" ];do kill -0 "$worker";sleep .01;done
kill -STOP "$worker";paused=yes
awk 'BEGIN{for(i=0;i<60000;i++)printf "%c",23}' >"$work/payload"
for index in 0 1 2 3 4 5;do
 cat "$work/peers/1/host/socket/local" "$work/payload" >"$work/peers/1/out/.next"
 mv "$work/peers/1/out/.next" "$work/peers/1/out/$index"
done
sleep .25
[ -f "$work/peers/1/sender" ]
read -r sender <"$work/peers/1/sender";kill -0 "$sender"
: >"$work/peers/1/stop"
kill -CONT "$worker";paused=no
wait "$worker";worker=
[ -f "$work/peers/1/reader-stopped" ]
if kill -0 "$sender" 2>/dev/null;then exit 1;fi
while read -r actor;do if kill -0 "$actor" 2>/dev/null;then exit 1;fi;done <"$work/peers/1/actors"
printf 'PASS: stopped base terminates a blocked sender and retires all recorded actors\n'
