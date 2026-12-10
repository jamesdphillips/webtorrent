# Hold only authenticated NEW-generation successes; old consent stays live.
browser_receive_packet() {
 if [ "$signal_role" = offer ]&&[ "${restart_state-idle}" = checking ]&&[ -f "$root/../new-reply-hold" ];then
  dd if="$udp_dir/packet" bs=1 skip=28 >"$root/hold.body" 2>/dev/null||return 1
  hold_kind=$(od -An -N2 -tx1 "$root/hold.body"|tr -d ' \n')||return 1
  if [ "$hold_kind" = 0101 ]&&ice_auth "$password" <"$root/hold.body" >"$root/hold.authenticated";then
   hold_serial=${hold_serial-0};[ "$hold_serial" -lt 64 ]||return 1
   mkdir -p "$root/held-replies"||return 1
   cp "$udp_dir/packet" "$root/held-replies/$hold_serial.packet"||return 1
   printf '%s %s %s %s\n' "${tcp_connection:--}" "${tcp_role:--}" "${tcp_receive_base:--}" "$local_endpoint" >"$root/held-replies/$hold_serial.meta"||return 1
   hold_serial=$((hold_serial+1));: >"$root/../new-reply-held"
   return 0
  fi
 fi
 browser_receive_packet_native
}
browser_receive_tick() {
 browser_receive_tick_native||return 1
 [ -f "$root/../new-reply-hold" ]&&return 0
 for held in "$root/held-replies/"*.packet;do
  [ -f "$held" ]||continue
  read -r tcp_connection tcp_role tcp_receive_base local_endpoint <"${held%.packet}.meta"||return 1
  [ "$tcp_connection" != - ]||tcp_connection=
  [ "$tcp_role" != - ]||tcp_role=
  [ "$tcp_receive_base" != - ]||tcp_receive_base=
  udp_dir=$root/received;cp "$held" "$udp_dir/packet"||return 1
  browser_receive_packet_native||return 1
  rm "$held" "${held%.packet}.meta"||return 1
 done
 tcp_connection=;tcp_receive_base=
}
