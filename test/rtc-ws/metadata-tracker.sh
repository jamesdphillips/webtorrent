set -eu
root=$1;pinger=
. "$LIB_DIR/core/children.sh"
. "$TEST_WS_ROOT/server-io.sh"
trap 'stop_children "$pinger"' 0
trap 'exit 143' INT HUP TERM
ws_upgrade
ws_receive >"$root/started.json"
jq -ce 'select(.action=="announce" and .event=="started" and .numwant==0)|{action:"announce",info_hash:.info_hash,complete:1,incomplete:1,interval:120}' "$root/started.json" >"$root/update.json"
ws_send_file "$root/update.json"
while :;do
    ws_receive >"$root/message.json"
    if jq -e '(.offers|length)==1 and .offers[0].offer.type=="offer"' "$root/message.json" >/dev/null;then break;fi
done
cp "$root/message.json" "$root/selected.json"
jq -r '.offers[0].offer.sdp' "$root/selected.json" >"$root/offer.sdp"
jq -r '.offers[0].offer_id|explode[]' "$root/selected.json" |
    awk '$1<0||$1>255{exit 1}{printf "%02x",$1}END{print ""}' >"$root/offer-id"
: >"$root/offer-ready"
tries=0
until [ -s "$root/answer.json" ];do tries=$((tries+1));[ "$tries" -lt 1800 ];sleep .05;done
ws_send_file "$root/answer.json"
(
    tries=0
    until [ -f "$root/drain-ping" ];do tries=$((tries+1));[ "$tries" -lt 3600 ];sleep .05;done
    printf '\211\005drain';: >"$root/ping-sent"
) &pinger=$!
while :;do
    ws_receive >"$root/message.json"
    if jq -e '.control=="pong" and .hex=="647261696e"' "$root/message.json" >/dev/null;then
        : >"$root/pong-before-stop"
    elif jq -e '.event=="stopped"' "$root/message.json" >/dev/null;then
        [ -f "$root/pong-before-stop" ]
        read -r contact <"$root/native-path"
        for item in owner.status owner.phase stream.status;do cp "$contact/$item" "$root/client-$item";done
        [ -f "$contact/stream/shutdown-complete" ];: >"$root/client-shutdown-complete"
        : >"$root/stopped"
    elif jq -e '.control=="close" and .code==1000' "$root/message.json" >/dev/null;then
        [ -f "$root/stopped" ];wait "$pinger";pinger=
        printf '\210\002\003\350';: >"$root/server-complete";break
    else ws_send_file "$root/update.json";fi
done
