. "$LIB_DIR/native/datagram.sh"
. "$ICE_ROOT/multi-helper.sh"
STUN_WIRE_ROOT=$project/test/stun-wire
. "$STUN_WIRE_ROOT/sign.sh"
restart_probe_job=;udp_pid=;udp_reader=
restart_probe_open(){
 work=$base;udp_binary=$base/clock;restart_probe_job=;probe_index=0
 case $RTC_TRAFFIC_CARRIER in
  udp) staged_endpoint=$(awk 'NF==4{print $2;exit}' "$contact/restart1/new-bases");;
  tcp) staged_endpoint=$(awk '$5=="passive"{print $2;exit}' "$contact/restart1/new-bases");;
  *) return 1;;
 esac
 probe_port=$(printf '%s\n' "$staged_endpoint"|cut -d: -f3)
 "$udp_binary" resolve 127.0.0.1 "$probe_port" >"$base/staged.address"
 if [ "$RTC_TRAFFIC_CARRIER" = udp ];then
  "$udp_binary" resolve 127.0.0.1 0 >"$base/probe-bind"
  udp_open "$base/independent-probe" 0 "$base/probe-bind"
  restart_probe_port=$(od -An -v -tu1 "$udp_dir/local"|awk -f "$ICE_ROOT/endpoint.awk"|cut -d: -f3)
 else
  mkdir "$base/independent-probe" "$base/probe-observe"
  cp "$base/staged.address" "$base/independent-probe/server.address"
  "$peer_shell" "$ICE_ROOT/tcp-active-owner.sh" "$base/independent-probe" 127.0.0.1 "$probe_port" 127.0.0.1 "$$" "$udp_binary" >"$base/probe.log" 2>&1 &restart_probe_job=$!
  traffic_wait "$base/independent-probe/ready"
  restart_probe_port=$(od -An -v -tu1 "$base/independent-probe/local.address"|awk -f "$ICE_ROOT/endpoint.awk"|cut -d: -f3)
 fi
}
restart_probe_request(){
 staged_ufrag=$(sed -n 's/^a=ice-ufrag://p' "$contact/restart.out.sdp")
 staged_password=$(sed -n 's/^a=ice-pwd://p' "$contact/restart.out.sdp")
 awk -v username="$staged_ufrag:$1" -v transaction="$2" -v role=controlled -f "$STUN_WIRE_ROOT/request.awk" >"$base/probe.unsigned"
 early_sign "$base/probe.unsigned" "$staged_password" "$base/probe.request"
 if [ "$RTC_TRAFFIC_CARRIER" = udp ];then udp_send "$base/staged.address" "$base/probe.request"
 else ice_queue_send "$base/independent-probe" "$base/staged.address" "$base/probe.request";fi
 probe_limit=$(($(transport_now "$udp_binary")+3000))
 while :;do
  [ "$(transport_now "$udp_binary")" -lt "$probe_limit" ]||{ printf 'FAIL: staged Binding reply missed deadline\n' >&2;return 1; }
  if [ "$RTC_TRAFFIC_CARRIER" = udp ];then
   udp_timeout 200;probe_code=0;udp_receive||probe_code=$?
  else
   probe_record=$base/independent-probe/stun/$probe_index
   if [ ! -f "$probe_record" ];then sleep .025;continue;fi
   udp_dir=$base/probe-observe;cp "$probe_record" "$udp_dir/packet";udp_packet
   probe_index=$((probe_index+1));probe_code=0
  fi
  case $probe_code in 0) ;;2) continue;;*) return 1;;esac
  if early_check_response "$udp_dir/body" "$staged_password" "$2" >"$base/probe.fields" 2>/dev/null;then
   grep -qx "4 7f000001 $restart_probe_port" "$base/probe.fields";return
  fi
 done
}
restart_probe_close(){
 if [ "$RTC_TRAFFIC_CARRIER" = udp ];then udp_close
 else stop_children "$restart_probe_job";restart_probe_job=;fi
}
