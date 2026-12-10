. "$PROJECT_TEST_ROOT/rtc-record-snapshot.sh"
# The traffic runner's existing300s guard bounds incomplete-record waits.
rtc_snapshot_pump() {
 for snapshot_owner in "${left-}" "${right-}";do
  [ -n "$snapshot_owner" ]&&kill -0 "$snapshot_owner" 2>/dev/null||return 1
 done
 sleep .02||return 1
}
traffic_wait() (
 limit=$(($(transport_now "$base/clock")+180000))
 until [ -f "$1" ];do
  for job in "$left" "$right";do [ -z "$job" ]||kill -0 "$job"||exit 1;done
  [ "$(transport_now "$base/clock")" -lt "$limit" ]||exit 1
  sleep .02
 done
)
wait_file(){ traffic_wait "$1"; }
traffic_expect() (
 expected=$1;side=$2;shift 2
 read -r index <"$base/$side/request"||exit 1
 printf '%s\n' "$*" >"$base/$side/commands/.next"||exit 1
 mv "$base/$side/commands/.next" "$base/$side/commands/$index"||exit 1
 traffic_wait "$base/$side/responses/$index"||exit 1
 [ "$(cat "$base/$side/responses/$index")" = "$expected" ]||exit 1
 printf '%s\n' "$((index+1))" >"$base/$side/request"
)
traffic_post(){ traffic_expect ACCEPTED "$@"; }
traffic_reject(){ traffic_expect REJECTED "$@"; }
traffic_notice() (
 side=$1;wanted=$2;payload=$3
 read -r serial <"$base/$side/notice"||exit 1
 path=$base/$side/messages/$(((serial-1)%64))
 traffic_wait "$path.ready"||exit 1
 read -r ready <"$path.ready"||exit 1
 [ "$ready" = "$serial" ]||exit 1
 read -r seen type stream ppid size label protocol extra <"$path.meta"||exit 1
 [ "$seen" = "$serial" ]&&[ "$type" = "$wanted" ]&&[ "$stream" = "$sid" ]&&[ "$label" = - ]&&[ "$protocol" = - ]&&[ -z "$extra" ]||exit 1
 expected=53;case $wanted in OPEN) expected=50;;CLOSE) expected=0;;esac
 [ "$ppid" = "$expected" ]&&[ "$size" = "$(wc -c <"$payload"|tr -d ' ')" ]||exit 1
 cmp "$payload" "$path.data"||exit 1
 rm "$path.ready" "$path.meta" "$path.data"||exit 1
 traffic_post "$side" consume "$serial"||exit 1
 printf '%s\n' "$((serial+1))" >"$base/$side/notice"
)
traffic_roundtrip() {
 traffic_size=512
 if [ "$1" -ge 3 ]&&[ -n "${RTC_TRAFFIC_NEW_LIMIT-}" ]&&[ "$RTC_TRAFFIC_NEW_LIMIT" -lt 512 ];then traffic_size=$RTC_TRAFFIC_NEW_LIMIT;fi
 awk -v phase="$1" -v n="$traffic_size" 'BEGIN{for(i=0;i<n;i++)printf "%c",(i+phase)%256}' >"$base/payload"||return 1
 hex=$(od -An -v -tx1 "$base/payload"|tr -d ' \n')||return 1
 traffic_post a send "$sid" 53 "$hex"&&traffic_notice b MESSAGE "$base/payload"||return 1
 traffic_post b send "$sid" 53 "$hex"&&traffic_notice a MESSAGE "$base/payload"||return 1
 printf '%s %s %s\n' "$1" "$traffic_size" "$traffic_size" >>"$base/verified"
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
traffic_sdp_forward() {
 if [ -n "${RTC_TRAFFIC_NEW_LIMIT-}" ];then
  awk -v n="$RTC_TRAFFIC_NEW_LIMIT" '{if($0~/^a=max-message-size:/)$0="a=max-message-size:"n;print}' "$1" >"$2"
 else cp "$1" "$2";fi
}
traffic_peer_limits() {
 [ -n "${RTC_TRAFFIC_NEW_LIMIT-}" ]||return 0
 for side in a b;do
  read -r port limit <"$base/$side/sctp"||return 1
  [ "$limit" = "$RTC_TRAFFIC_NEW_LIMIT" ]||return 1
 done
 awk -v n="$((RTC_TRAFFIC_NEW_LIMIT+1))" 'BEGIN{for(i=0;i<n;i++)printf "%c",i%256}' >"$base/oversize"||return 1
 hex=$(od -An -v -tx1 "$base/oversize"|tr -d ' \n')||return 1
 traffic_reject a send "$sid" 53 "$hex"&&traffic_reject b send "$sid" 53 "$hex"||return 1
 printf 'PASS: changed SDP peer limits apply in both directions and reject oversized sends\n'
}
