browser_association_plan() {
 read -r association_peer association_max <"$restart_stage/sctp"||return 1
 read -r association_old_peer ignored <"$root/sctp"||return 1
 association_old_local=${CHANNEL_LOCAL_PORT-5000}
 if [ "$1" = offer ];then
  association_local=$association_old_local
  if [ "$association_peer" = 0 ];then association_local=0
  elif [ "$association_peer" != "$association_old_peer" ]||[ "$association_old_local" = 0 ];then
   association_local=$((association_old_local%65535+1))
   if [ "$association_old_local" = 0 ];then
    association_local=5000
    [ ! -f "$root/sctp-last-local" ]||read -r association_local <"$root/sctp-last-local"||return 1
   fi
  fi
 else
  read -r association_local <"$restart_stage/local-port"||return 1
  if [ "$association_local" = 0 ];then [ "$association_peer" = 0 ]||return 1
  elif [ "$association_peer" = 0 ];then association_local=0
  elif [ "$association_old_local" != 0 ]&&[ "$association_old_peer" != 0 ]&&[ "$association_local" != "$association_old_local" ]&&[ "$association_peer" = "$association_old_peer" ];then return 1;fi
 fi
 printf '%s\n' "$association_local" >"$restart_stage/local-port"||return 1
 if [ "$association_local" != "$association_old_local" ]||[ "$association_peer" != "$association_old_peer" ]||[ "$association_local" = 0 ];then : >"$restart_stage/association-change";fi
}
browser_association_hold() {
 [ -f "$restart_stage/association-change" ]||[ -f "$restart_stage/identity-change" ]||return 0
 [ ! -f "$restart_stage/identity-change" ]||: >"$root/identity-transition"
 : >"$root/association-transition";rm -f "$root/dtls-drained"
}
browser_peer_settings() {
 if [ -f "$restart_stage/association-change" ];then browser_association_tick
 else browser_peer_limit;fi
}
