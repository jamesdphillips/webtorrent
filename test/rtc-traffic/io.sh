traffic_wait() (
 limit=$(($(transport_now "$base/clock")+180000))
 until [ -f "$1" ];do
  for job in "$left" "$right";do [ -z "$job" ]||kill -0 "$job"||exit 1;done
  [ "$(transport_now "$base/clock")" -lt "$limit" ]||exit 1
  sleep .02
 done
)
wait_file(){ traffic_wait "$1"; }
traffic_post() (
 side=$1;shift
 read -r index <"$base/$side/request"||exit 1
 printf '%s\n' "$*" >"$base/$side/commands/.next"||exit 1
 mv "$base/$side/commands/.next" "$base/$side/commands/$index"||exit 1
 traffic_wait "$base/$side/responses/$index"||exit 1
 [ "$(cat "$base/$side/responses/$index")" = ACCEPTED ]||exit 1
 printf '%s\n' "$((index+1))" >"$base/$side/request"
)
traffic_notice() (
 side=$1;wanted=$2;payload=$3
 read -r serial <"$base/$side/notice"||exit 1
 path=$base/$side/messages/$(((serial-1)%64))
 traffic_wait "$path.ready"||exit 1
 read -r ready <"$path.ready"||exit 1
 [ "$ready" = "$serial" ]||exit 1
 read -r seen type stream ppid size label protocol extra <"$path.meta"||exit 1
 [ "$seen" = "$serial" ]&&[ "$type" = "$wanted" ]&&[ "$stream" = "$sid" ]&&[ "$label" = - ]&&[ "$protocol" = - ]&&[ -z "$extra" ]||exit 1
 expected=53;[ "$wanted" != OPEN ]||expected=50
 [ "$ppid" = "$expected" ]&&[ "$size" = "$(wc -c <"$payload"|tr -d ' ')" ]||exit 1
 cmp "$payload" "$path.data"||exit 1
 rm "$path.ready" "$path.meta" "$path.data"||exit 1
 traffic_post "$side" consume "$serial"||exit 1
 printf '%s\n' "$((serial+1))" >"$base/$side/notice"
)
traffic_roundtrip() {
 awk -v phase="$1" 'BEGIN{for(i=0;i<512;i++)printf "%c",(i+phase)%256}' >"$base/payload"||return 1
 hex=$(od -An -v -tx1 "$base/payload"|tr -d ' \n')||return 1
 traffic_post a send "$sid" 53 "$hex"&&traffic_notice b MESSAGE "$base/payload"||return 1
 traffic_post b send "$sid" 53 "$hex"&&traffic_notice a MESSAGE "$base/payload"||return 1
 printf '%s 512 512\n' "$1" >>"$base/verified"
}
traffic_unchanged() {
 for peer in client answer;do
  restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
  rtc_restart_retained "$peer"&&rtc_restart_association "$peer"||return 1
 done
}
traffic_closed() (
 limit=$(($(transport_now "$base/clock")+180000))
 until awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$1/channel.stats";do
  kill -0 "$left"&&kill -0 "$right"||exit 1
  [ "$(transport_now "$base/clock")" -lt "$limit" ]||exit 1
  sleep .02
 done
)
