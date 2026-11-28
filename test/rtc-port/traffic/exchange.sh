traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
read -r client_role <"$contact/dtls-client";sid=0;[ "$client_role" = yes ]||sid=1
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 rtc_restart_snapshot "$peer"
 for file in selected active-bases ufrag password dtls-base dtls-connection;do cp "$restart_root/$file" "$tracker/restart-$peer/$file";done
done
traffic_roundtrip 1
port_signal(){ printf '%s %s %s\n' "$2" "$3" "${4-}" >"$1/restart.next"&&mv "$1/restart.next" "$1/restart.request"; }
port_wait(){
 port_deadline=$(($(transport_now "$base/clock")+${4-15000}))
 until [ -f "$1/$2" ]&&[ "$(awk 'NR==1{print $1}' "$1/$2")" = "$3" ];do
  kill -0 "$left";kill -0 "$right"
  [ ! -f "$1/restart.failed" ]||{ cat "$1/restart.failed" >&2;return 1; }
  [ "$(transport_now "$base/clock")" -lt "$port_deadline" ]||{ printf 'FAIL: port update %s missing %s\n' "$3" "$2" >&2;return 1; }
  sleep .02
 done
}
. "$TRAFFIC_ROOT/ports.sh"
