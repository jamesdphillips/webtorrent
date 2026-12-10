# Test-only native answerer carrier preparation; normal ICE loops remain unchanged.
if [ "$signal_role" = answer ];then
 tcp_local_role=active
 tcp_logical=$(awk '$5=="active"{print $2;exit}' "$root/bases")
 tcp_peer=$(awk '$5=="passive"{print $3;exit}' "$root/resolved")
 [ -n "$tcp_logical" ]&&[ -n "$tcp_peer" ]
 browser_tcp_active
 tcp_directory=$root/tcp/$tcp_send_serial
 hold_deadline=$(($(transport_now "$udp_binary")+10000))
 until [ -f "$tcp_directory/ready" ];do
  [ "$(transport_now "$udp_binary")" -lt "$hold_deadline" ];sleep .025
 done
 browser_tcp_endpoints;browser_tcp_ready "$tcp_send_serial"
 printf '%s\n' "$tcp_send_serial" >"$root/fixture-carrier-ready"
 until [ -f "$root/start" ];do
  [ "$(transport_now "$udp_binary")" -lt "$((hold_deadline+20000))" ];sleep .025
 done
fi
. "$LIB_DIR/rtc/browser-loop.sh"
