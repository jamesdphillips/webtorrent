browser_tcp_discover() {
 while read -r tcp_base_id tcp_logical ignored ignored tcp_local_role;do
  [ "$tcp_local_role" = passive ]||continue
  case ${restart_state-idle} in
   gather-offer|gather-answer|await-answer|resolve) [ "$tcp_base_id" -lt "$((restart_serial*256))" ]||[ -n "${staged_password-}" ]||continue;;
  esac
  for tcp_directory in "$root/base$tcp_base_id"/connections/*;do
   [ -f "$tcp_directory/ready" ]&&[ ! -f "$tcp_directory/registry" ]||continue
   browser_tcp_endpoints||return 1
   read -r tcp_peer <"$tcp_directory/peer.endpoint"||return 1
   tcp_code=0;browser_tcp_register||tcp_code=$?
   case $tcp_code in 0) browser_tcp_ready "$tcp_send_serial"||return 1;;2) continue;;*) return 1;;esac
  done
 done <"$root/bases"
}
browser_tcp_lost() {
 ice_event tcp-lost "$(transport_now "$udp_binary")" "$tcp_connection"||return 1
 [ "$event" = TCP-CLOSED ]||return 1
 : >"$tcp_meta/lost"
 if [ -f "$tcp_meta/pending" ];then
  while read -r pending_token ignored;do ice_event tcp-abort "$pending_token"||return 1;done <"$tcp_meta/pending"
  rm "$tcp_meta/pending"||return 1
 fi
 if [ "${consent_connection-}" = "$tcp_connection" ];then
  printf '0\n' >"$tcp_receive_base/consent-until"
  : >"$root/restart-data-paused";rm -f "$root/consent-started"
 fi
 if [ -f "$tcp_meta/process" ];then
  read -r tcp_child <"$tcp_meta/process"||return 1
  wait "$tcp_child"||:
  next_tcp_jobs=;for job in $tcp_jobs;do [ "$job" = "$tcp_child" ]||next_tcp_jobs="$next_tcp_jobs $job";done
  tcp_jobs=$next_tcp_jobs
 fi
}
browser_tcp_poll() {
 browser_tcp_discover||return 1
 for tcp_meta in "$root"/tcp-meta/*;do
  [ -f "$tcp_meta/open" ]||continue
  if [ -f "$tcp_meta/lost" ];then browser_tcp_retire||return 1;continue;fi
  tcp_connection=${tcp_meta##*/};tcp_receive_base=$root/tcp/$tcp_connection;tcp_directory=$tcp_receive_base
  if [ -f "$tcp_receive_base/ready" ];then
   if [ ! -f "$tcp_meta/ready" ];then browser_tcp_endpoints&&browser_tcp_ready "$tcp_connection"||return 1;fi
   browser_tcp_pending||return 1
   read -r tcp_role ignored ignored <"$tcp_meta/route"||return 1
   read -r local_endpoint <"$tcp_receive_base/local.endpoint"||return 1
   browser_receive_base||return 1
  fi
  tcp_died=no
  if [ ! -d "$tcp_receive_base" ]||[ -f "$tcp_receive_base/owner.status" ]||[ -f "$tcp_receive_base/reaped" ];then tcp_died=yes
  elif [ -f "$tcp_meta/process" ];then
   read -r tcp_child <"$tcp_meta/process"||return 1
   kill -0 "$tcp_child" 2>/dev/null||tcp_died=yes
  fi
  if [ "$tcp_died" = yes ];then
   queued=no
   for packet in "$tcp_receive_base"/in/[0-9]* "$tcp_receive_base"/stun/[0-9]*;do [ ! -f "$packet" ]||queued=yes;done
   [ "$queued" = yes ]||browser_tcp_lost||return 1
  fi
 done
 tcp_connection=;tcp_receive_base=
}
browser_tcp_retire() {
 tcp_retire_serial=${tcp_meta##*/}
 tcp_retire_path=$root/tcp/$tcp_retire_serial
 if [ -d "$tcp_retire_path" ]&&[ ! -f "$tcp_meta/process" ]&&[ ! -f "$tcp_retire_path/reaped" ];then return 0;fi
 tcp_retire_directory=$(readlink "$tcp_retire_path")||return 1
 rm "$tcp_retire_path"||return 1
 rm -rf "$tcp_retire_directory" "$tcp_meta"
}
