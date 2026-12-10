model_open(){
 root=$(mktemp -d /private/tmp/webtorrent-early-model.XXXXXXXX);work=$root
 mkfifo "$root/events";exec 5<>"$root/events"
 ice_multi_awk -v output="$root/output" -v ready="$root/ready" -f "$MODEL_ROOT/fixture.awk" -f "$ICE_ROOT/multi-agent.awk" <"$root/events" 5>&- 2>"$root/agent.error" &agent=$!
 printf 'model files=%s\n' "$root"
 now=100;serial=0
}
model_close(){
 kill "$agent";wait "$agent" 2>/dev/null||:;agent=
 exec 5>&-
 [ ! -s "$root/agent.error" ]||{ cat "$root/agent.error" >&2;return 1; }
}
expect(){
 expected=$1;shift;ice_event "$@"
 [ "$event${token:+ $token}" = "$expected" ]||{ printf 'FAIL: %s gave %s %s\n' "$*" "$event" "$token" >&2;return 1; }
}
model_request(){
 username=$1;role=$2;tie=$3;nominate=$4;priority=$5;unknown=$6
 serial=$((serial+1));transaction=$(printf '%024x' "$serial")
 awk -v username="$username" -v role="$role" -v tie="$tie" -v nominate="$nominate" -v priority="$priority" -v unknown="$unknown" -v transaction="$transaction" -f "$MODEL_ROOT/request.awk" >"$root/unsigned"
 early_sign "$root/unsigned" "$send_password" "$root/request"
 ice_auth "$receive_password" <"$root/request" >"$root/accepted"
 hex=$(ice_hex_file "$root/accepted");now=$((now+1))
}
model_send(){
 send_context=$1;send_expected=$2
 if [ "$send_context" = tcp-request ]||[ "$send_context" = tcp-old-request ]||[ "$send_context" = tcp-stage-request ];then
  expect "$send_expected" "$send_context" "$now" 1 passive "$hex"
 else expect "$send_expected" "$send_context" "$now" "$source" "$local_base" "$hex";fi
 if [ "$send_expected" = 'REPLY 0' ];then
  ice_write_hex "$payload" >"$root/reply.unsigned"
  ice_seal "$receive_password" <"$root/reply.unsigned" >"$root/reply"
  early_check_response "$root/reply" "$receive_password" "$transaction" >"$root/reply.fields"
  printf '%s\n' "$source"|awk -F: '{print $1,$2,$3}' >"$root/reply.expected"
  cmp "$root/reply.fields" "$root/reply.expected"
 fi
}
