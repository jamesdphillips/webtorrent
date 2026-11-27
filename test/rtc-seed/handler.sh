set -eu
root=$1;hub=${root%/*};role=${root##*/};writer=
. "$LIB_DIR/core/children.sh"
. "$TEST_WS_ROOT/server-io.sh"
trap 'stop_children "$writer"' 0
trap 'exit 143' HUP INT TERM
ws_upgrade
"$peer_shell" "$RTC_SEED_TEST_DIR/frame.sh" "$root" >"$root/started.next"
jq -e '.action=="announce" and .event=="started" and (.peer_id|length)==20 and (.info_hash|length)==20' "$root/started.next" >/dev/null
if [ "$role" = seed ];then jq -e '.left==0 and .numwant==0' "$root/started.next" >/dev/null;fi
mv "$root/started.next" "$root/started.json"
jq -c '{action:"announce",info_hash:.info_hash,complete:1,incomplete:0,interval:120}' "$root/started.json" >"$root/update.json"
ws_send_file "$root/update.json"
"$peer_shell" "$RTC_SEED_TEST_DIR/send.sh" "$root" "$hub" "$role" &writer=$!
while :;do
 if ! "$peer_shell" "$RTC_SEED_TEST_DIR/frame.sh" "$root" >"$root/message.next";then
  [ "$role" = seed ]&&[ -f "$hub/download/closed" ]||exit 1
  : >"$root/disconnected";break
 fi
 mv "$root/message.next" "$root/message.json"
 if jq -e '.control=="close" and .code==1000' "$root/message.json" >/dev/null;then
  : >"$root/closed";printf '\210\002\003\350';break
 fi
 if jq -e '.event=="stopped"' "$root/message.json" >/dev/null;then : >"$root/stopped";continue;fi
 if [ "$role" = seed ];then
  if jq -e '.answer.type=="answer"' "$root/message.json" >/dev/null;then
   jq -e --slurpfile offer "$hub/download/offer.json" --slurpfile seed "$root/started.json" \
    '.offer_id==$offer[0].offer_id and .to_peer_id==$offer[0].peer_id and .info_hash==$offer[0].info_hash and .peer_id==$seed[0].peer_id' "$root/message.json" >/dev/null
   jq -c '{action:"announce",answer:.answer,offer_id:.offer_id,peer_id:.peer_id,info_hash:.info_hash}' "$root/message.json" >"$hub/download/answer.next"
   mv "$hub/download/answer.next" "$hub/download/answer.json"
  fi
 elif [ ! -f "$root/offer.json" ]&&jq -e '(.offers|length)>0' "$root/message.json" >/dev/null;then
  jq -e --slurpfile seed "$hub/seed/started.json" '.info_hash==$seed[0].info_hash and .offers[0].offer.type=="offer"' "$root/message.json" >/dev/null
  jq -c '{action:"announce",offer:.offers[0].offer,offer_id:.offers[0].offer_id,peer_id:.peer_id,info_hash:.info_hash}' "$root/message.json" >"$root/offer.next"
  mv "$root/offer.next" "$root/offer.json"
 fi
done
wait "$writer";writer=
