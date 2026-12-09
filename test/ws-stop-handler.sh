set -eu
root=$1
. "$TEST_WS_ROOT/server-io.sh"
. "$LIB_DIR/core/children.sh"
nap=;trap 'stop_children "$nap"' 0;trap 'exit 143' HUP INT TERM
pause(){ sleep "$1" &nap=$!;wait "$nap";nap=; }
if [ "${WS_STOP_STAGE-}" = reconnect ]&&[ "$WS_STOP_MODE" = late ];then
 cr=$(printf '\r')
 while IFS= read -r line;do [ "$line" != "$cr" ]||break;done
 : >"$root/reconnect-pending"
 dd bs=1 count=1 >"$root/reconnect-extra" 2>/dev/null
 [ ! -s "$root/reconnect-extra" ];: >"$root/reconnect-eof";exit 0
fi
ws_upgrade
ws_receive >"$root/started.json"
jq -e '.event=="started" and .numwant==0 and .left==0' "$root/started.json" >/dev/null
: >"$root/started"
if [ "$WS_STOP_MODE" = early ];then
 result=0;ws_receive >"$root/after-start"||result=$?
 [ "$result" != 0 ];: >"$root/early-eof";exit 0
fi
jq -c '{action:"announce",info_hash:.info_hash,complete:1,incomplete:0,interval:120}' "$root/started.json" >"$root/update.json"
if [ "${WS_STOP_STAGE-}" = reconnect ];then : >"$root/reconnect-pending"
else ws_send_file "$root/update.json";fi
if [ "${WS_STOP_STAGE-}" != reconnect ]&&{ [ "$WS_STOP_MODE" = late ]||[ "$WS_STOP_MODE" = late-update ]; };then
 until [ -f "$root/disconnect" ];do pause .02;done
 printf '\210\002\003\350'
 ws_receive >"$root/close-reply.json"
 jq -e '.control=="close" and .code==1000' "$root/close-reply.json" >/dev/null
 : >"$root/first-complete";exit 0
fi
while :;do
 if ! ws_receive >"$root/message.json";then printf 'FAIL: EOF before stopped/close1000\n' >&2;exit 1;fi
 if jq -e '.event=="stopped"' "$root/message.json" >/dev/null;then
  jq -e '.left==0 and .uploaded==40000' "$root/message.json" >/dev/null
  : >"$root/stopped"
 elif jq -e '.control=="close" and .code==1000' "$root/message.json" >/dev/null;then
  [ -f "$root/stopped" ]
  case $WS_STOP_MODE in repeat) pause .5;;noack) : >"$root/close-seen";pause 30;;esac
  printf '\210\002\003\350';: >"$root/complete";exit 0
 fi
done
