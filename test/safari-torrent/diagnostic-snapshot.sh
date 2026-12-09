# Private read-only fixture state; files may contain local endpoint names.
diagnostic_snapshot() (
 contact=$1;target=$2;phase=$3;elapsed=$4
 mkdir -p "$target"
 printf 'phase %s elapsed_ms %s\n' "$phase" "$elapsed" >"$target/timing"
 for item in owner owner.phase owner.status stream.owner component.status remote-plan resolved.next resolved addresses agent.error output transcript events.audit bases hosts base-jobs selected channel.stats app.metrics;do
  [ ! -f "$contact/$item" ]||tail -c 16384 "$contact/$item" >"$target/$item" 2>/dev/null||:
 done
 for item in remote-ready awaiting-remote answered channel-established dtls-started dtls-ready dtls-drained consent-started channel.shutdown release-timeout stop stream/shutdown-complete;do
  [ ! -f "$contact/$item" ]||printf '%s\n' "$item" >>"$target/markers"
 done
 for file in resolved.next resolved;do
  [ ! -f "$target/$file" ]||awk '{n++;f[$3~/^6:/?6:4]++}END{printf "records %d IPv4 %d IPv6 %d\n",n,f[4],f[6]}' "$target/$file" >"$target/$file.counts"
 done
 [ ! -f "$contact/events.audit" ]||awk '{n[$1]++}END{for(k in n)print k,n[k]}' "$contact/events.audit" >"$target/events.counts"
 for base in "$contact"/base[0-9]*;do
  [ -d "$base" ]||continue
  name=${base##*/};mkdir -p "$target/$name"
  for file in actors owner-pid endpoint controller-in controller-out stun-in stun-out dropped ready reader-stopped writer-stopped trace;do
   [ ! -f "$base/$file" ]||tail -c 4096 "$base/$file" >"$target/$name/$file" 2>/dev/null||:
  done
  for lane in in stun out;do
   [ ! -d "$base/$lane" ]||find "$base/$lane" -type f -print|awk -v lane="$lane" 'END{print lane,NR}' >>"$target/$name/queue-counts"
  done
  [ ! -f "$contact/$name.log" ]||tail -c 4096 "$contact/$name.log" >"$target/$name/log" 2>/dev/null||:
 done
 {
  for file in "$contact/owner" "$contact/stream.owner" "$contact"/base*/owner-pid;do [ ! -f "$file" ]||cat "$file";done
  find "$contact" -type f \( -name actors -o -name dtls-actors \) -exec cat {} \;
 } 2>/dev/null|awk 'NF==1&&$1~/^[0-9]+$/&&$1>1'|LC_ALL=C sort -u >"$target/owned-pids"
 ps -ax -o pid= -o ppid= -o state= -o etime= -o comm=|awk '
  FNR==NR{owned[$1]=1;next}{n++;id[n]=$1;parent[$1]=$2;line[$1]=$0}
  END{for(pass=0;pass<8;pass++)for(i=1;i<=n;i++)if(owned[parent[id[i]]])owned[id[i]]=1
   for(i=1;i<=n;i++)if(owned[id[i]])print line[id[i]]}' "$target/owned-pids" - >"$target/owned-processes"
 pids=$(awk '{printf "%s%s",sep,$1;sep=","}' "$target/owned-processes")
 if [ -n "$pids" ];then
  ps -p "$pids" -o pid= -o ppid= -o args= 2>/dev/null|awk '/ resolve /' >"$target/resolver-processes"||:
 fi
)
