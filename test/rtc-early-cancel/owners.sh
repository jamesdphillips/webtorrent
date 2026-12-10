cancel_snapshot(){
 ps -axww -o pid=,ppid=,lstart=,stat=,command= >"$work/ps.before"
 awk -v owner="$left" -v fixture="$$" '
 {pid[NR]=$1;parent[$1]=$2;line[$1]=$0}
 END{
  if(parent[owner]!=fixture)exit 1
  for(i=1;i<=NR;i++){
   id=pid[i];p=parent[id];depth=0
   while(p&&p!=owner&&depth++<128)p=parent[p]
   if(p==owner)print id
  }
 }' "$work/ps.before" >"$work/left.actors"
 owned_resolver=$(awk -v owner="$left" -v path="$work/a/udp" '$2==owner&&index($0,path)&&index($0,"early-fixture.local"){print $1}' "$work/ps.before")
 case $owned_resolver in ''|*[!0-9]*) owned_resolver=;;esac
}
cancel_clean(){
 result=$?;trap - 0;trap '' HUP INT TERM
 if [ -n "${owned_resolver-}" ];then
  owned_command=$(ps -ww -p "$owned_resolver" -o command= 2>/dev/null)||owned_command=
  original_start=$(cancel_start "$owned_resolver")
  current_start=$(ps -p "$owned_resolver" -o lstart= 2>/dev/null|awk '{$1=$1;print}')
  [ "$original_start" = "$current_start" ]||owned_command=
  case $owned_command in *"$work/a/udp"*early-fixture.local*)
   kill "$owned_resolver" 2>/dev/null||:
   cleanup_limit=$(($(transport_now "$udp_binary")+3000))
   while kill -0 "$owned_resolver" 2>/dev/null;do
    [ "$(transport_now "$udp_binary")" -lt "$cleanup_limit" ]||break;sleep .025
   done;;esac
 fi
 stop_children "$left" "$right" "$probe_job" "$turn_job";udp_close
 find "$work/a" "$work/b" "$work/probe" -type f \( -name owner-pid -o -name actors -o -name worker-pid \) >"$work/cleanup.files"
 : >"$work/cleanup.ids"
 while IFS= read -r file;do cat "$file" >>"$work/cleanup.ids";done <"$work/cleanup.files"
 [ ! -f "$work/left.actors" ]||cat "$work/left.actors" >>"$work/cleanup.ids"
 sort -nu "$work/cleanup.ids" >"$work/cleanup.unique"
 cleanup_limit=$(($(transport_now "$udp_binary")+3000))
 while :;do
  living=0
  while IFS= read -r actor;do cancel_alive "$actor"&&living=$((living+1))||:;done <"$work/cleanup.unique"
  [ "$living" != 0 ]||break
  [ "$(transport_now "$udp_binary")" -lt "$cleanup_limit" ]||{ result=1;break; }
  sleep .025
 done
 printf 'cleanup actors=%s\n' "$living"
 printf 'cancel result=%s files=%s\n' "$result" "$work"
 exit "$result"
}
cancel_retired(){
 limit=$(($(transport_now "$udp_binary")+5000))
 while :;do
  living=0
  while IFS= read -r actor;do cancel_alive "$actor"&&living=$((living+1))||:;done <"$work/left.actors"
  [ "$living" != 0 ]||break
  if [ "$(transport_now "$udp_binary")" -ge "$limit" ];then
   printf 'FAIL: %s owned descendants survived cancellation\n' "$living" >&2;return 1
  fi
  sleep .025
 done
}

cancel_start(){ awk -v wanted="$1" '$1==wanted{print $3,$4,$5,$6,$7}' "$work/ps.before"; }
cancel_alive(){
 case $1 in ''|*[!0-9]*) printf 'invalid actor=%s\n' "$1" >&2;return 0;;esac
 kill -0 "$1" 2>/dev/null||return 1
 original_start=$(cancel_start "$1")
 current_start=$(ps -p "$1" -o lstart= 2>/dev/null|awk '{$1=$1;print}')
 [ -n "$current_start" ]||return 1
 if [ -n "$original_start" ]&&[ "$original_start" != "$current_start" ];then
  printf 'reused PID=%s old=%s current=%s\n' "$1" "$original_start" "$current_start" >>"$work/pid-reuse"
  return 1
 fi
 if [ ! -f "$work/live-$1" ];then
  printf 'expected fixture=%s recorded PID=%s\n' "$work" "$1" >"$work/live-$1"
  ps -ww -p "$1" -o pid=,ppid=,lstart=,stat=,command= >>"$work/live-$1" 2>/dev/null||:
  if [ -x /usr/sbin/lsof ];then /usr/sbin/lsof -nP -a -p "$1" -d cwd -Fn >>"$work/live-$1" 2>/dev/null||:;fi
 fi
 return 0
}
