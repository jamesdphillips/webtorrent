browser_tcp_active() {
 for tcp_meta in "$root"/tcp-meta/*;do
  [ -f "$tcp_meta/route" ]&&[ ! -f "$tcp_meta/lost" ]||continue
  read -r tcp_match_role tcp_match_local tcp_match_peer <"$tcp_meta/route"||return 1
  if [ "$tcp_match_role $tcp_match_local $tcp_match_peer" = "$tcp_local_role $tcp_logical $tcp_peer" ];then
   tcp_send_serial=${tcp_meta##*/};return 0
  fi
 done
 [ "$tcp_local_role" = active ]||return 1
 tcp_directory=$root/tcp-owned/$((tcp_serial+1));mkdir "$tcp_directory"||return 1
 ice_route "$tcp_logical" "$root/tcp.source"||return 1
 tcp_source_host=$route_host
 ice_route "$tcp_peer" "$tcp_directory/server.address"||return 1
 tcp_target_host=$route_host;tcp_target_port=$route_port
 tcp_code=0;browser_tcp_register||tcp_code=$?
 if [ "$tcp_code" != 0 ];then rm -rf "$tcp_directory";return "$tcp_code";fi
 "$peer_shell" "$ICE_ROOT/tcp-active-owner.sh" "$tcp_directory" "$tcp_target_host" "$tcp_target_port" "$tcp_source_host" "$$" "$udp_binary" \
  5>&- 6>&- >"$tcp_directory/log" 2>&1 &tcp_child=$!
 tcp_jobs="$tcp_jobs $tcp_child"
 printf '%s\n' "$tcp_child" >"$tcp_meta/process"
}
browser_tcp_check() {
 read -r tcp_logical tcp_peer tcp_local_role tcp_send_serial <<EOF_ROUTE
$token $payload
EOF_ROUTE
 if [ "$tcp_send_serial" = - ];then
  tcp_code=0;browser_tcp_active||tcp_code=$?
  case $tcp_code in 0) ;;2) ice_event tcp-abort "$1";return;;*) return 1;;esac
 fi
 if [ -f "$root/tcp-meta/$tcp_send_serial/ready" ];then browser_tcp_bind "$1" "$2" "$tcp_send_serial"
 else printf '%s %s\n' "$1" "$2" >>"$root/tcp-meta/$tcp_send_serial/pending";fi
}
browser_tcp_bind() {
 tcp_check_token=$1;tcp_check_nonce=$2;tcp_check_serial=$3
 ice_event destination "$tcp_check_token"||return 1
 [ "$event" = TCP-TARGET ]||return 0
 ice_event bind "$(transport_now "$udp_binary")" "$tcp_check_token" "$tcp_check_nonce" "$tcp_check_serial"||return 1
 [ "$event" = BOUND ]||return 0
 read -r tcp_match_role tcp_match_local tcp_match_peer <"$root/tcp-meta/$tcp_check_serial/route"||return 1
 ice_route "$tcp_match_peer" "$root/$tcp_check_token.to"||return 1
 ice_tcp_send "$tcp_check_serial" "$root/$tcp_check_token.to" "$root/$tcp_check_token"||return 1
 printf '%s tcp %s\n' "$tcp_check_token" "$tcp_check_serial" >>"$root/sent"
}
browser_tcp_pending() {
 [ ! -f "$tcp_meta/pending" ]||{
  mv "$tcp_meta/pending" "$tcp_meta/dispatch"||return 1
  while read -r pending_token pending_nonce;do
   browser_tcp_bind "$pending_token" "$pending_nonce" "$tcp_connection"||return 1
  done <"$tcp_meta/dispatch"
  rm "$tcp_meta/dispatch"||return 1
 }
}
