. "$EARLY_ROOT/audit.sh"
. "$EARLY_ROOT/retire.sh"
early_request(){
 awk -v username="$1" -v transaction="$2" -v role=controlled -f "$STUN_WIRE_ROOT/request.awk" >"$work/unsigned"
 early_sign "$work/unsigned" "$3" "$work/request"
}
early_probe_reply(){
 expected_nonce=$1
 probe_deadline=$(($(transport_now "$udp_binary")+3000))
 while :;do
  [ "$(transport_now "$udp_binary")" -lt "$probe_deadline" ]||{ printf 'FAIL: no immediate pre-answer authenticated Binding reply\n' >&2;return 1; }
  code=0;early_probe_receive||code=$?
  case $code in 0) ;;2) continue;;*) return 1;;esac
  for rejected_nonce in "$bad_name_nonce" "$bad_mac_nonce";do
   if early_check_response "$udp_dir/body" "$a_password" "$rejected_nonce" >"$work/rejected.fields" 2>/dev/null;then
    printf 'FAIL: invalid username or integrity received authenticated success\n' >&2;return 1
   fi
  done
  if early_check_response "$udp_dir/body" "$a_password" "$expected_nonce" >"$work/probe.fields" 2>/dev/null;then break;fi
 done
 probe_port=$(printf '%s\n' "$probe_endpoint"|cut -d: -f3)
 grep -qx "$expect_family $expect_hex $probe_port" "$work/probe.fields"
}
early_peer_reply(){
 response_deadline=$(($(transport_now "$udp_binary")+3000))
 while :;do
  kill -0 "$left";kill -0 "$right"
  [ "$(transport_now "$udp_binary")" -lt "$response_deadline" ]||{ printf 'FAIL: actual peer lacks immediate authenticated Binding reply\n' >&2;return 1; }
  for record in "$peer_queue/stun/"*;do
   [ -f "$record" ]||continue
   dd if="$record" bs=1 skip=28 >"$work/response" 2>/dev/null
   if early_check_response "$work/response" "$a_password" "$1" >"$work/peer.fields" 2>"$work/inspect.error";then
    b_port=$(printf '%s\n' "$b_endpoint"|cut -d: -f3)
    grep -qx "$expect_family $expect_hex $b_port" "$work/peer.fields";return
   fi
  done
  sleep .025
 done
}
early_assert_replay(){
 replay_deadline=$(($(transport_now "$udp_binary")+10000))
 until [ -f "$work/a/events.audit" ]&&awk -v source="$b_endpoint" '$1=="deferred"&&$4==source&&$5==0{found=1}END{exit !found}' "$work/a/events.audit";do
  kill -0 "$left";[ "$(transport_now "$udp_binary")" -lt "$replay_deadline" ];sleep .025
 done
 [ ! -f "$work/b/start" ]
 : >"$work/b/start"
 early_wait "$work/a/selected" "$left";early_wait "$work/b/selected" "$right"
 early_request "$a_ufrag:strangerpeer" "$post_nonce" "$a_password"
 early_probe_send;early_probe_reply "$post_nonce"
 early_post_snapshot
 early_actor_prepare
 : >"$work/a/stop";: >"$work/b/stop"
 wait "$left";left=;wait "$right";right=
 stop_children "$probe_job";probe_job=
 if [ "${RTC_EARLY_CARRIER-udp}" = relay ];then early_relay_close;fi
 awk -v bad="$probe_endpoint" '$1=="pair"&&$4==bad{bad_pair=1}END{exit bad_pair}' "$work/a/events.audit"
}
early_counts(){
 if [ "${RTC_EARLY_CARRIER-udp}" = udp ];then
 peer_replies=0;wrong_replies=0;post_replies=0
 for record in "$work/a/base1/capture/control-out-"*;do
  case $record in *.time) awk '$1>=64{exit 1}' "$record";continue;;esac
  [ -f "$record" ]||continue
  dd if="$record" bs=1 skip=28 >"$work/response" 2>/dev/null
  if early_check_response "$work/response" "$a_password" "$peer_nonce" >"$work/fields" 2>/dev/null;then peer_replies=$((peer_replies+1));fi
  if early_check_response "$work/response" "$a_password" "$wrong_nonce" >"$work/fields" 2>/dev/null;then wrong_replies=$((wrong_replies+1));fi
  if early_check_response "$work/response" "$a_password" "$post_nonce" >"$work/fields" 2>/dev/null;then post_replies=$((post_replies+1));fi
 done
 [ "$peer_replies" = 1 ]&&[ "$wrong_replies" = 1 ]&&[ "$post_replies" = 1 ]
 fi
 early_retired
}
