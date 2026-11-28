set -eu
cd "$(dirname "$0")/.."
project=${RTC_PROJECT-$PWD}
LIB_DIR=$project/lib;ICE_ROOT=${IDLE_ICE_ROOT-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/base-consent.sh"
. "$ICE_ROOT/base-trace.sh"
. "$ICE_ROOT/base-writer.sh"
work=$(mktemp -d /private/tmp/webtorrent-base-idle.XXXXXXXX)
base=$work/base;mkdir -p "$base/out" "$base/host"
writer=;worker=;guard=;udp_pid=;udp_reader=
clean(){
 result=$?;stop_children "$guard" "$worker" "$writer";udp_close
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Idle fixture: %s (exit%s)\n' "$work" "$result";fi
}
trap clean 0
trap 'exit 124' USR2
udp_binary=$work/udp;build_datagram "$udp_binary"
"$udp_binary" resolve 127.0.0.1 0 >"$work/bind"
udp_open "$base/host/socket" 0 "$work/bind"
(base_writer) &writer=$!
exec 7>&-
(
 trap - 0
 nap=;trap 'stop_children "$nap"' 0
 trap 'exit 143' INT HUP TERM
 sleep 15 &nap=$!;wait "$nap"||exit
 kill -USR2 "$$"
) &guard=$!
sleep 2
printf 'idle reader probe' >"$work/payload"
cat "$udp_dir/local" "$work/payload" >"$base/out/.next";mv "$base/out/.next" "$base/out/0"
udp_generation=1;timeouts=0
while :;do
 code=0;udp_receive||code=$?
 case $code in 0) break;;2) timeouts=$((timeouts+1));;*) exit 1;;esac
done
cmp "$work/payload" "$udp_dir/body"
printf 'Idle timeout records before payload: %s\n' "$timeouts"
[ "$timeouts" = 0 ]
: >"$base/stop"
code=0;udp_receive||code=$?;[ "$code" = 2 ]
: >"$base/reader-stopped";wait "$writer";writer=
printf 'PASS: idle writer emits no timeout backlog, forwards exact payload and wakes its reader once on stop\n'
udp_close
BROWSER_STUN_ENDPOINTS= "${ICE_PEER_SHELL-dash}" "$ICE_ROOT/base-worker.sh" "$work/managed" 127.0.0.1 0 idle "$$" "$udp_binary" proxy >"$work/managed.log" 2>&1 &worker=$!
until [ -f "$work/managed/ready" ];do kill -0 "$worker";sleep .01;done
: >"$work/managed/stop";wait "$worker";worker=
[ -f "$work/managed/reader-stopped" ]
while read -r actor;do if kill -0 "$actor" 2>/dev/null;then exit 1;fi;done <"$work/managed/actors"
printf 'PASS: stopped base reader acknowledges its writer and every recorded actor retires\n'
