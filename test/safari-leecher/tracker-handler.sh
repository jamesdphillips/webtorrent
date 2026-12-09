set -eu
root=$1
. "$SAFARI_LEECHER_ROOT/server-io.sh"
ws_upgrade
ws_receive >"$root/started.json"
jq -ce 'select(.action=="announce" and .event=="started" and .left==0 and .numwant==0 and (.peer_id|length)==20)|{action:"announce",info_hash:.info_hash,complete:1,incomplete:1,interval:120}' "$root/started.json" >"$root/update.json"
ws_send_file "$root/update.json"
tries=0
until [ -s "$root/offer.json" ];do tries=$((tries+1));[ "$tries" -lt 9000 ];sleep .05;done
jq -e --slurpfile seed "$root/started.json" '.action=="announce" and .offer.type=="offer" and .info_hash==$seed[0].info_hash and (.peer_id|length)==20 and (.offer_id|length)==20' "$root/offer.json" >/dev/null
ws_send_file "$root/offer.json";: >"$root/offer-sent"
while :;do
 ws_receive >"$root/message.json"
 if jq -e '.answer.type=="answer"' "$root/message.json" >/dev/null;then
  jq -e --slurpfile offer "$root/offer.json" --slurpfile seed "$root/started.json" '.offer_id==$offer[0].offer_id and .to_peer_id==$offer[0].peer_id and .info_hash==$offer[0].info_hash and .peer_id==$seed[0].peer_id' "$root/message.json" >/dev/null
  cp "$root/message.json" "$root/answer.next";mv "$root/answer.next" "$root/answer.json";: >"$root/answer-ready"
  printf '\211\005drain';: >"$root/ping-sent"
 elif jq -e '.control=="pong" and .hex=="647261696e"' "$root/message.json" >/dev/null;then : >"$root/pong-before-stop"
 elif jq -e '.event=="stopped"' "$root/message.json" >/dev/null;then
  [ -f "$root/pong-before-stop" ];cp "$root/message.json" "$root/stopped.json";: >"$root/stopped"
 elif jq -e '.control=="close" and .code==1000' "$root/message.json" >/dev/null;then
  [ -f "$root/stopped" ];printf '\210\002\003\350';: >"$root/complete";break
 else ws_send_file "$root/update.json";fi
done
