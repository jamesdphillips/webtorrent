early_probe_send(){
 if [ "${RTC_EARLY_CARRIER-udp}" != tcp ];then udp_send "$work/a.address" "$work/request"
 else ice_queue_send "$work/probe" "$work/a.address" "$work/request";fi
}
early_probe_receive(){
 if [ "${RTC_EARLY_CARRIER-udp}" != tcp ];then udp_timeout 200;udp_receive;return;fi
 record=$work/probe/stun/$probe_index
 [ -f "$record" ]||{ sleep .025;return 2; }
 udp_dir=$work/probe-observe;cp "$record" "$udp_dir/packet";udp_packet
 probe_index=$((probe_index+1))
}
early_peer_send(){ ice_queue_send "$peer_queue" "$work/a.address" "$work/request"; }
early_carrier_open(){
 if [ "${RTC_EARLY_CARRIER-udp}" != tcp ];then
  read -r ignored a_endpoint ignored ignored <"$work/a/bases"
  read -r ignored b_endpoint ignored ignored <"$work/b/bases"
  peer_queue=$work/b/base1
 else
  early_wait "$work/b/fixture-carrier-ready" "$right"
  read -r serial <"$work/b/fixture-carrier-ready"
  peer_queue=$work/b/tcp/$serial
  a_endpoint=$(awk '$5=="passive"{print $2;exit}' "$work/a/bases")
  read -r b_endpoint <"$peer_queue/local.endpoint"
 fi
 a_port=$(printf '%s\n' "$a_endpoint"|cut -d: -f3)
 "$udp_binary" resolve "$early_host" "$a_port" >"$work/a.address"
 "$udp_binary" resolve "$early_host" 0 >"$work/probe.address"
 if [ "${RTC_EARLY_CARRIER-udp}" != tcp ];then
  udp_open "$work/probe" 0 "$work/probe.address"
  probe_endpoint=$(od -An -v -tu1 "$udp_dir/local"|awk -f "$ICE_ROOT/endpoint.awk")
 else
  mkdir "$work/probe" "$work/probe-observe";cp "$work/a.address" "$work/probe/server.address"
  "$peer_shell" "$ICE_ROOT/tcp-active-owner.sh" "$work/probe" "$early_host" "$a_port" "$early_host" "$$" "$udp_binary" >"$work/probe.log" 2>&1 &probe_job=$!
  early_wait "$work/probe/ready" "$probe_job"
  probe_endpoint=$(od -An -v -tu1 "$work/probe/local.address"|awk -f "$ICE_ROOT/endpoint.awk")
  probe_index=0
 fi
}
