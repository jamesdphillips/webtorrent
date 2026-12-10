. "$EARLY_ROOT/actor-info.sh"
# watch_parent polls250ms. Four polls cover owner and keeper edges plus cleanup.
early_retired(){
 : >"$work/actors.initial-live"
 while IFS=' ' read -r actor role;do
  prefix=$work/actor-identities/$actor
  [ ! -f "$prefix.retired" ]||continue
  ps -p "$actor" -o lstart= >"$prefix.current-start" 2>/dev/null||:
  if [ -s "$prefix.current-start" ]&&cmp -s "$prefix.before.start" "$prefix.current-start";then
   printf '%s %s %s\n' "$(transport_now "$udp_binary")" "$actor" "$role" >>"$work/actors.initial-live"
   early_actor_info "$actor" "$prefix.first-live"||:
   if [ -s "$prefix.first-live.process" ]&&! early_actor_owned "$prefix.first-live";then printf 'identity-no-longer-fixture\n' >"$prefix.retired";fi
  fi
 done <"$work/actor-records"
 retire_start=$(transport_now "$udp_binary");retire_limit=$((retire_start+4*250))
 while :;do
  : >"$work/actors.live"
  while IFS=' ' read -r actor role;do
   prefix=$work/actor-identities/$actor
   [ ! -f "$prefix.retired" ]||continue
   ps -p "$actor" -o lstart= >"$prefix.current-start" 2>/dev/null||:
   if [ ! -s "$prefix.current-start" ];then printf 'gone\n' >"$prefix.retired";continue;fi
   if ! cmp -s "$prefix.before.start" "$prefix.current-start";then
    early_actor_info "$actor" "$prefix.reused"||:
    printf 'PID-reused\n' >"$prefix.retired";continue
   fi
   printf '%s %s\n' "$actor" "$role" >>"$work/actors.live"
  done <"$work/actor-records"
  retire_now=$(transport_now "$udp_binary")
  printf '%s %s\n' "$retire_now" "$(wc -l <"$work/actors.live")" >>"$work/retirement.log"
  [ -s "$work/actors.live" ]||return 0
  if [ "$retire_now" -ge "$retire_limit" ];then
   fatal=no
   while IFS=' ' read -r actor role;do
    prefix=$work/actor-identities/$actor
    if early_actor_info "$actor" "$prefix.final-live"&&cmp -s "$prefix.before.start" "$prefix.final-live.start"&&early_actor_owned "$prefix.final-live";then
     printf 'FAIL: owned actor %s (%s) retains its pre-stop identity after four250ms watcher polls; see actor-identities\n' "$actor" "$role" >&2
     fatal=yes
    else printf 'gone-or-identity-changed-at-final-read\n' >"$prefix.retired";fi
   done <"$work/actors.live"
   [ "$fatal" != yes ]||return 1
   printf '%s 0\n' "$(transport_now "$udp_binary")" >>"$work/retirement.log";return 0
  fi
  sleep .025
 done
}
