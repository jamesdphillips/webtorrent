# Observe explicit failures without changing the bind function's call context.
traffic_server_trace_install() {
 rm "$base/runtime/browser-server.sh"||return 1
 sed -e '/^browser_server_bind() {/a\
 traffic_server_begin
' -e '/\/usr\/sbin\/lsof/i\
        server_lsof_status=0
' -e 's@2>/dev/null||:@2>>"$root/server.lsof.stderr"||server_lsof_status=$?@' \
  -e 's/return 1/{ traffic_server_failure; return 1; }/g' \
  "$LIB_DIR/rtc/browser-server.sh" >"$base/runtime/browser-server.sh"||return 1
 printf '. "$PROJECT_TEST_ROOT/rtc-traffic/server-trace.sh"\n' >>"$base/runtime/browser-server.sh"
}
traffic_server_begin() {
 server_initial_identity=$(ps -p "$client" -o pid=,ppid=,stat=,lstart=,args= 2>/dev/null||:)
 server_begin=$(transport_now "$udp_binary")||server_begin=unknown
 return 0
}
traffic_server_failure() {
 traffic_server_observe||:
 return 0
}
traffic_server_observe() {
 server_end=$(transport_now "$udp_binary")||server_end=unknown
 server_elapsed=unknown
 case $server_begin:$server_end in *[!0-9:]*|:|*:|:*) ;;*) server_elapsed=$((server_end-server_begin));;esac
 server_process_state=$(ps -p "$client" -o stat= 2>/dev/null||:)
 server_alive=exited
 if kill -0 "$client" 2>/dev/null;then
  case $server_process_state in Z*) ;;*) server_alive=live;;esac
 fi
 {
  printf 'tag=rtc-traffic-server-bind result=1 elapsed_ms=%s tries=%s lsof_status=%s native=%s\n' \
   "$server_elapsed" "${server_tries-unset}" "${server_lsof_status-unset}" "$server_alive"
  printf 'native_pid=%s parent_shell=%s\ninitial_identity=%s\ncurrent_identity=\n' "$client" "$$" "$server_initial_identity"
  ps -p "$client" -o pid=,ppid=,stat=,lstart=,args= 2>/dev/null||:
 } >"$root/server.bind.failure"
 if [ "$server_alive" = exited ];then
  server_native_status=0;wait "$client"||server_native_status=$?
  printf 'native_wait_status=%s\n' "$server_native_status" >>"$root/server.bind.failure"
 fi
}
