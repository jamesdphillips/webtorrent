rtc_restart_snapshot() {
 mkdir "$tracker/restart-$1"||return 1
 for restart_file in channel.ids channel.key dtls-actors;do
  cp "$restart_root/$restart_file" "$tracker/restart-$1/$restart_file"||return 1
 done
 rtc_record_snapshot "$restart_root/channel.stats" "$tracker/restart-$1/stats" 8 rtc_snapshot_pump||return 1
 awk '$7=="ESTABLISHED"{print $8}' "$tracker/restart-$1/stats" >"$tracker/restart-$1/tag"
 [ -s "$tracker/restart-$1/tag" ]||return 1
 read -r restart_socket <"$restart_root/dtls-connection"||return 1
 printf '%s\n' "$restart_socket" >"$tracker/restart-$1/socket"
 restart_path=$restart_root/tcp/$restart_socket
 if [ -z "$restart_socket" ];then
  read -r restart_local <"$restart_root/dtls-base"||return 1
  restart_id=$(awk -v endpoint="$restart_local" 'NF==4&&$2==endpoint{print $1;n++}END{if(n!=1)exit 1}' "$restart_root/active-bases")||return 1
  restart_path=$restart_root/base$restart_id
 fi
 printf '%s\n' "$restart_path" >"$tracker/restart-$1/path"
 read -r restart_owner <"$restart_path/owner-pid"||return 1
 printf '%s\n' "$restart_owner" >"$tracker/restart-$1/owner"
}
rtc_restart_retained() {
 read -r restart_socket <"$tracker/restart-$1/socket"||return 1
 if [ -n "$restart_socket" ];then
  [ -f "$restart_root/tcp-meta/$restart_socket/ready" ]&&[ ! -f "$restart_root/tcp-meta/$restart_socket/lost" ]||return 1
 else
  read -r restart_path <"$tracker/restart-$1/path"||return 1
  [ -f "$restart_path/ready" ]&&[ ! -f "$restart_path/stop" ]||return 1
 fi
 read -r restart_owner <"$tracker/restart-$1/owner"||return 1
 kill -0 "$restart_owner"||return 1
}
rtc_restart_association() {
 for restart_file in channel.ids channel.key dtls-actors;do
  cmp "$restart_root/$restart_file" "$tracker/restart-$1/$restart_file"||return 1
 done
 rtc_record_snapshot "$restart_root/channel.stats" "$tracker/restart-$1/current.stats" 8 rtc_snapshot_pump||return 1
 restart_tag=$(awk '$7=="ESTABLISHED"{print $8}' "$tracker/restart-$1/current.stats")||return 1
 [ "$restart_tag" = "$(cat "$tracker/restart-$1/tag")" ]||return 1
 read -r restart_native <"$restart_root/dtls-actors"||return 1
 kill -0 "$restart_native"||return 1
}
rtc_restart_wait() {
 restart_deadline=$(($(transport_now "$base/clock")+240000))
 until [ -f "$restart_root/restart.done" ];do
  [ ! -f "$restart_root/restart.failed" ]||{ cat "$restart_root/restart.failed" >&2;return 1; }
  kill -0 "$client"&&kill -0 "$answerer"||return 1
  [ "$(transport_now "$base/clock")" -lt "$restart_deadline" ]||return 1
  sleep .05
 done
 [ "$(cat "$restart_root/restart.done")" = 1 ]
}
rtc_restart_retired() {
 restart_deadline=$(($(transport_now "$base/clock")+15000))
 read -r restart_socket <"$tracker/restart-$1/socket"||return 1
 read -r restart_owner <"$tracker/restart-$1/owner"||return 1
 read -r restart_path <"$tracker/restart-$1/path"||return 1
 while [ -e "$restart_path" ]||[ -L "$restart_path" ]||{ [ -n "$restart_socket" ]&&[ -d "$restart_root/tcp-meta/$restart_socket" ]; }||kill -0 "$restart_owner" 2>/dev/null;do
  [ "$(transport_now "$base/clock")" -lt "$restart_deadline" ]||return 1
  sleep .05
 done
}
