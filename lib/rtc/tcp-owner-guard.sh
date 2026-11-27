tcp_owner_guard() {
 trap - 0
 exec 7>&-
 tcp_guard_owner=$1;guard_sleep=
 trap 'stop_children "$guard_sleep"' 0
 trap 'exit 143' HUP INT TERM
 while kill -0 "$tcp_guard_owner" 2>/dev/null;do
  if ! kill -0 "$tcp_parent" 2>/dev/null;then kill -TERM "$tcp_guard_owner";return;fi
  if [ -f "$turn_stream/failed" ];then kill -USR2 "$tcp_guard_owner";return;fi
  if [ -f "$turn_stream/ended" ];then
   : >"$base/peer-ended"
   if [ "$tcp_encoding" = packet ]&&[ -f "$turn_stream/sender" ];then kill -USR1 "$tcp_guard_owner";fi
  elif ! kill -0 "$turn_stream_reader" 2>/dev/null;then kill -USR2 "$tcp_guard_owner";return;fi
  if [ ! -f "$base/ice-valid" ];then
   if ! guard_now=$(transport_now "$udp_binary")||[ "$guard_now" -ge "$tcp_auth_deadline" ];then
    : >"$base/auth-expired";kill -USR2 "$tcp_guard_owner";return
   fi
  fi
  if [ -f "$base/consent-until" ];then
   if ! base_deadline||! guard_now=$(transport_now "$udp_binary")||[ "$guard_now" -ge "$consent_until" ];then
    : >"$base/consent-stopped";kill -USR2 "$tcp_guard_owner";return
   fi
  fi
  sleep .025 &guard_sleep=$!;wait "$guard_sleep"||return;guard_sleep=
 done
}
