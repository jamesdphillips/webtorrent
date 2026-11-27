tcp_owner_output() {
 batch=0
 while [ "$batch" -lt 8 ]&&[ -f "$base/out/$tcp_out" ]&&[ ! -f "$base/peer-ended" ];do
  mv "$base/out/$tcp_out" "$base/sending"||return 1
  size=$(wc -c <"$base/sending")||return 1
  [ "$size" -ge 28 ]&&[ "$size" -le 65563 ]||return 1
  dd if="$base/sending" of="$base/to" bs=28 count=1 2>/dev/null||return 1
  udp_same_peer "$base/to" "$base/peer.address"||return 1
  if base_permitted;then
   dd if="$base/sending" of="$base/body" bs=28 skip=1 2>/dev/null||return 1
   code=0;tcp_frame_send "$base/to" "$base/body" "$tcp_encoding"||code=$?
   [ "$code" = 0 ]||[ -f "$base/peer-ended" ]||return 1
  else tcp_refused=$((tcp_refused+1));printf '%s\n' "$tcp_refused" >"$base/refused";fi
  tcp_out=$(((tcp_out+1)%32));batch=$((batch+1))
  printf '%s\n' "$tcp_out" >"$base/worker-out"||return 1
 done
}
tcp_owner_packet() {
 first=$(od -An -N1 -tu1 "$udp_dir/body"|awk 'NF{print $1;exit}')||return 1
 cat "$udp_dir/from" "$udp_dir/body" >"$udp_dir/packet"||return 1
 tcp_pending=yes
}
tcp_owner_input() {
 base_input_lane
 [ ! -f "$base/$input_lane/$input_index" ]||return 0
 base_input_queue||return 1
 tcp_pending=no
}
