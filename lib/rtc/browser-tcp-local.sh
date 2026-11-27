browser_tcp_listener() {
 base=$root/base$id
 mkdir "$base" "$base/host" "$base/connections"||return 1
 printf '%s\n' "$udp_binary" >"$base/binary"
 printf '%s\n' "$$" >"$base/parent"
 printf '%s %s %s\n' "$host" "$other" "$foundation" >"$base/config"
 "$udp_binary" resolve "$host" 0 >"$base/bind.address"||return 1
 tcp_listener_shell=$(command -v "$peer_shell")||return 1
 "$udp_binary" listen bind "$tcp_listener_shell" "$ICE_ROOT/tcp-listener-worker.sh" "$base" \
  <"$base/bind.address" >"$base/listener.log" 2>"$base/listener.err" &child=$!
 jobs="$jobs $child"
 gather_deadline=$(($(transport_now "$udp_binary")+10000))
 until [ -f "$base/ready" ];do
  kill -0 "$child" 2>/dev/null||return 1
  [ "$(transport_now "$udp_binary")" -lt "$gather_deadline" ]||return 1
  sleep .025
 done
 read -r endpoint <"$base/endpoint"||return 1
 read -r candidate component ignored priority ignored <"$base/host/candidate"||return 1
 printf '%s %s %s %s passive\n' "$id" "$endpoint" "$priority" "${candidate#candidate:}" >>"$root/bases"
}
browser_tcp_local() {
 id=0
 if [ -s "$root/bases" ];then id=$(awk '$1>n{n=$1}END{print n+0}' "$root/bases")||return 1;fi
 other=8191
 while read -r host foundation;do
  id=$((id+1));base=$root/base$id
  mkdir "$base" "$base/host"||return 1
  "$udp_binary" resolve "$host" 9 >"$base/host/address"||return 1
  od -An -v -tu1 "$base/host/address"|awk -f "$ICE_ROOT/endpoint.awk" >"$base/endpoint"||return 1
  read -r endpoint <"$base/endpoint"||return 1
  priority=$((90*16777216+(49152+other)*256+255))
  printf 'candidate:ta%s 1 TCP %s %s 9 typ host tcptype active\n' "$foundation" "$priority" "$host" >"$base/host/candidate"
  printf '%s %s %s ta%s active\n' "$id" "$endpoint" "$priority" "$foundation" >>"$root/bases"||return 1
  id=$((id+1));browser_tcp_listener||return 1
  other=$((other-1))
 done <"$root/hosts"
}
