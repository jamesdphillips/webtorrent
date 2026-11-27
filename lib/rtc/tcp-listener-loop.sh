tcp_listener_reap() {
 next_children=
 for entry in $children;do
  connection=${entry%:*};child=${entry#*:}
  if [ -f "$base/connections/$connection/owner.status" ]||! kill -0 "$child" 2>/dev/null;then
   result=0;wait "$child"||result=$?
   printf '%s\n' "$result" >"$base/connections/$connection/reaped"
   [ "$pending" != "$connection" ]||pending=
  else next_children="$next_children $entry";fi
 done
 children=$next_children
 if [ -n "$pending" ]&&[ -f "$base/connections/$pending/ready" ];then pending=;fi
}
tcp_listener_accept() {
 [ -z "$pending" ]||return 0
 count=0
 for path in "$base"/connections/*;do [ ! -d "$path" ]||count=$((count+1));done
 [ "$count" -lt "$limit" ]||return 0
 [ "$serial" -lt 2147483647 ]||return 1
 serial=$((serial+1));pending=$serial
 directory=$base/connections/$serial;mkdir "$directory"||return 1
 printf '%s\n' "$$" >"$directory/parent"
 cp "$base/binary" "$directory/binary"||return 1
 "$udp_binary" accept "$peer_shell" "$ICE_ROOT/tcp-passive-owner.sh" "$directory" \
  >"$directory/accept.log" 2>"$directory/error" &child=$!
 children="$children $serial:$child"
 printf '%s\n' "$child" >"$directory/process"
}
