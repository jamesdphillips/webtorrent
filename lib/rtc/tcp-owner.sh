. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/turn-stream.sh"
. "$ICE_ROOT/tcp-endpoint.sh"
. "$ICE_ROOT/base-consent.sh"
. "$ICE_ROOT/base-input.sh"
. "$ICE_ROOT/tcp-owner-loop.sh"
. "$ICE_ROOT/tcp-owner-guard.sh"
tcp_owner_init() {
 udp_pid=;udp_reader=;turn_stream_reader=;tcp_guard=;tcp_sender=
 trap tcp_owner_clean 0
 trap 'exit 143' HUP INT TERM
 trap 'exit 1' USR2
 trap 'stop_children "$tcp_sender"' USR1
 mkdir "$base/in" "$base/out" "$base/receive"
 printf '%s\n' "$$" >"$base/owner-pid"
 BASE_CONTROL_PRIORITY=yes;base_input_open
 for counter in controller-in controller-out worker-out;do printf '0\n' >"$base/$counter";done
 [ "${ICE_REQUIRE_CONSENT-no}" != yes ]||: >"$base/consent-required"
 tcp_out=0;tcp_pending=no;tcp_refused=0
}
tcp_owner_run() {
 udp_dir=$base/receive
 tcp_auth_timeout=${ICE_TCP_AUTH_TIMEOUT-39500}
 case $tcp_auth_timeout in ''|*[!0-9]*|???????????*) return 1;;esac
 [ "$tcp_auth_timeout" -gt 0 ]&&[ "$tcp_auth_timeout" -le 2147483647 ]||return 1
 tcp_auth_now=$(transport_now "$udp_binary")||return 1
 tcp_auth_deadline=$((tcp_auth_now+tcp_auth_timeout))
 tcp_owner_guard "$$" &tcp_guard=$!
 : >"$base/ready"
 while [ ! -f "$base/stop" ];do
  tcp_owner_output
  if [ "$tcp_pending" = yes ];then tcp_owner_input
  else
   code=0;turn_stream_read 0||code=$?
   case $code in
    0) tcp_owner_packet;tcp_owner_input;;
    1) [ -f "$turn_stream/ended" ]||exit 1;: >"$base/ended";break;;
    2) ;;
    *) exit 1;;
   esac
  fi
  sleep .01
 done
}
tcp_owner_clean() {
 code=$?;trap '' HUP INT TERM USR2 USR1
 stop_children "$tcp_guard" "$tcp_sender"
 if [ "$tcp_encoding" = native ];then turn_stream_close
 else exec 7>&-;stop_children "$turn_stream_reader";fi
 printf '%s\n' "$code" >"$base/owner.status"
}
tcp_owner_addresses() {
 for tcp_side in local peer;do
  tcp_socket_endpoint "$1" "$2" "$tcp_side" >"$base/$tcp_side.address"||return 1
 done
}
