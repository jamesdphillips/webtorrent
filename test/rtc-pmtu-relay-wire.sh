# The encoder is real; permission and socket output are component boundaries here.
turn_permitted(){ return 0; }
turn_packet_send(){ cp "$1" "$work/send-target";cp "$2" "$work/send-indication"; }
relay_wire_check() {
 probe_target=${1-1200}
 printf '%s 7 9 %s\n' "$pmtu_epoch" "$probe_target" >"$root/pmtu.probe"
 wire_id=9;wire_bytes=$((probe_target+37));before=$(wc -l <"$root/events")
 browser_pmtu_wire
 if [ "$expected_df" = 1 ];then
  [ "$pmtu_to" = "$root/pmtu.to" ]
  report=$(awk 'END{print $5}' "$root/events")
 else
  [ "$pmtu_to" = "$root/dtls-remote" ]
  [ "$(wc -l <"$root/events")" -eq "$before" ]
  wire_bytes=$((pmtu_min+37))
 fi
 awk -v n="$wire_bytes" 'BEGIN{for(i=0;i<n;i++)printf "%c",i%256}' >"$work/ciphertext"
 turn_dir=$root/base1/session
 turn_send "$endpoint" "$work/ciphertext" "$expected_df"
 udp_same_peer "$work/send-target" "$turn_dir/server"
 actual_df=$(od -An -N1 -tu1 "$work/send-target" | awk 'NF{print int($1/128);exit}')
 [ "$actual_df" = "$expected_df" ]
 if [ "$mode" = udp ];then
  ip_header=28;[ "$server_family" != 6 ]||ip_header=48
  full_size=$(($(wc -c <"$work/send-indication")+ip_header))
 else
  ip_header=28;[ "$peer_family" != 6 ]||ip_header=48
  full_size=$((wire_bytes+ip_header))
 fi
 if [ "$expected_df" = 1 ];then [ "$report" -eq "$full_size" ]
 else [ "$full_size" -le 576 ];fi
 turn_fields "$work/send-indication" 6 >"$work/fields"
 turn_load_fields "$work/fields"
 [ "$turn_class:$turn_have_data" = 1:yes ]
 [ "${#turn_data}" -eq "$((wire_bytes*2))" ]
}
