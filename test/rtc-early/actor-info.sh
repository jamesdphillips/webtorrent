# Private identities only: ps start time is the reuse key; all other fields aid diagnosis.
early_actor_info(){
 info_pid=$1;info_prefix=$2
 ps -p "$info_pid" -o lstart= >"$info_prefix.start" 2>/dev/null||return 1
 [ -s "$info_prefix.start" ]||return 1
 ps -p "$info_pid" -o pid=,ppid=,stat=,lstart=,comm=,args= >"$info_prefix.process" 2>/dev/null||:
 /usr/sbin/lsof -nP -a -p "$info_pid" -d cwd -Fn >"$info_prefix.cwd" 2>"$info_prefix.cwd-error"||:
 ps -p "$info_pid" -o lstart= >"$info_prefix.end-start" 2>/dev/null||return 1
 cmp -s "$info_prefix.start" "$info_prefix.end-start"
}
early_actor_owned(){ awk -v owned="$work/" 'index($0,owned){found=1}END{exit !found}' "$1.process"; }
early_actor_prepare(){
 mkdir "$work/actor-identities"
 find "$work/a" "$work/b" "$work/probe" -type f \( -name owner-pid -o -name actors -o -name worker-pid \) >"$work/pid-files"
 [ ! -d "$work/turnserver" ]||find "$work/turnserver" -type f \( -name owner-pid -o -name actors -o -name worker-pid \) >>"$work/pid-files"
 : >"$work/actor-records"
 while IFS= read -r file;do
  role_line=0
  while IFS= read -r actor;do
   role_line=$((role_line+1))
   case $actor in ''|*[!0-9]*) return 1;;esac
   [ "$actor" -gt 1 ]||return 1
   printf '%s %s:%s\n' "$actor" "$file" "$role_line" >>"$work/actor-records"
   prefix=$work/actor-identities/$actor
   printf '%s:%s\n' "$file" "$role_line" >>"$prefix.roles"
   [ ! -f "$prefix.checked" ]||continue
   if early_actor_info "$actor" "$prefix.before";then
    # The unique case directory in argv identifies the expected socket/owner task.
    if early_actor_owned "$prefix.before";then
     printf 'fixture-command\n' >"$prefix.ownership"
    else
     printf 'FAIL: cannot establish recorded actor %s ownership (%s)\n' "$actor" "$file" >&2;return 1
    fi
   else printf 'gone-or-changing-before-stop\n' >"$prefix.retired";fi
   : >"$prefix.checked"
  done <"$file"
 done <"$work/pid-files"
 awk '!seen[$1]++' "$work/actor-records" >"$work/actor-records.next"
 mv "$work/actor-records.next" "$work/actor-records"
}
