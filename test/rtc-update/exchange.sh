traffic_wait "$contact/channel-established"
traffic_wait "$answer/channel-established"
read -r client_role <"$contact/dtls-client"
case $client_role in yes) sid=0;;no) sid=1;;*) exit 1;;esac
traffic_post a open "$sid" - -
traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 rtc_restart_snapshot "$peer"
 for file in selected active-bases ufrag password dtls-base dtls-connection;do
  cp "$restart_root/$file" "$tracker/restart-$peer/$file"
 done
done
traffic_roundtrip 1
update_signal(){ printf '%s %s\n' "$2" "$3" >"$1/restart.next"&&mv "$1/restart.next" "$1/restart.request"; }
update_wait(){
 update_deadline=$(($(transport_now "$base/clock")+10000))
 until [ -f "$1/$2" ]&&[ "$(awk 'NR==1{print $1}' "$1/$2")" = "$3" ];do
  kill -0 "$left";kill -0 "$right"
  if [ "$(transport_now "$base/clock")" -ge "$update_deadline" ];then printf 'FAIL: update %s did not produce %s\n' "$3" "$2" >&2;return 1;fi
  sleep .02
 done
}
update_stable(){
 traffic_unchanged||return 1
 for peer in client answer;do
  restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
  for file in selected active-bases ufrag password dtls-base dtls-connection;do
   cmp "$restart_root/$file" "$tracker/restart-$peer/$file"||return 1
  done
 done
}
. "$TRAFFIC_ROOT/reject.sh"
. "$TRAFFIC_ROOT/updates.sh"
