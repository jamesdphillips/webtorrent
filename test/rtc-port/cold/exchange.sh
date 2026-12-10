traffic_wait "$contact/dtls-ready";traffic_wait "$answer/dtls-ready"
read -r client_role <"$contact/dtls-client";sid=0;[ "$client_role" = yes ]||sid=1
for side in a b;do
 port_root=$base/$side;mkdir "$base/old-$side"
 [ -f "$port_root/sctp-disabled" ]&&[ ! -f "$port_root/channel.shutdown" ]||exit 1
 rtc_record_snapshot "$port_root/channel.stats" "$port_root/test-channel.stats" 8 rtc_snapshot_pump||exit 1
 awk '$1==0&&$2==0&&$7=="CLOSED"{ok=1}END{exit !ok}' "$port_root/test-channel.stats"
 for file in dtls-actors selected active-bases ufrag password dtls-base dtls-connection channel.ids channel.key;do cp "$port_root/$file" "$base/old-$side/$file";done
 read -r connection <"$port_root/dtls-connection"||:
 if [ -n "$connection" ];then owner_path=$port_root/tcp/$connection
 else
  read -r endpoint <"$port_root/dtls-base"
  id=$(awk -v e="$endpoint" '$2==e{print $1;exit}' "$port_root/active-bases")
  owner_path=$port_root/base$id
 fi
 cat "$owner_path/owner-pid" >"$base/old-$side/owner"
done
[ "$(sed -n 's/^a=sctp-port://p' "$answer/answer.sdp")" = 0 ]
idle_ms=${RTC_PORT_IDLE_MS-0}
case $idle_ms in ''|*[!0-9]*|???????*) exit 2;;esac
[ "$idle_ms" -le 190000 ]||exit 2
idle_start=$(transport_now "$base/clock");idle_until=$((idle_start+idle_ms))
while [ "$(transport_now "$base/clock")" -lt "$idle_until" ];do kill -0 "$left";kill -0 "$right";sleep .5;done
idle_end=$(transport_now "$base/clock")
printf '%s %s\n' "$idle_start" "$idle_end" >"$base/disabled-idle"
for port_root in "$contact" "$answer";do
 rtc_record_snapshot "$port_root/channel.stats" "$port_root/test-channel.stats" 8 rtc_snapshot_pump||exit 1
 awk '$1==0&&$2==0&&$7=="CLOSED"{ok=1}END{exit !ok}' "$port_root/test-channel.stats"
done
traffic_reject a open "$sid" - -
offerer=$contact;receiver=$answer
[ "${RTC_PORT_INITIAL_ZERO-offer}" != answer ]||{ offerer=$answer;receiver=$contact; }
printf '1 port 6001\n' >"$offerer/restart.next";mv "$offerer/restart.next" "$offerer/restart.request"
traffic_wait "$offerer/restart.out.ready"
cp "$offerer/restart.out.sdp" "$receiver/restart.in.sdp"
printf '1 remote-offer\n' >"$receiver/restart.next";mv "$receiver/restart.next" "$receiver/restart.request"
traffic_wait "$receiver/restart.out.ready"
cp "$receiver/restart.out.sdp" "$offerer/restart.in.sdp"
printf '1 remote-answer\n' >"$offerer/restart.next";mv "$offerer/restart.next" "$offerer/restart.request"
traffic_wait "$contact/restart.done";traffic_wait "$answer/restart.done"
for side in a b;do
 port_root=$base/$side
 [ ! -f "$port_root/sctp-disabled" ]
 for file in dtls-actors selected active-bases ufrag password dtls-base dtls-connection;do cmp "$port_root/$file" "$base/old-$side/$file";done
 ! cmp -s "$port_root/channel.ids" "$base/old-$side/channel.ids"||exit 1
 ! cmp -s "$port_root/channel.key" "$base/old-$side/channel.key"||exit 1
 read -r owner <"$base/old-$side/owner";kill -0 "$owner"
 while read -r actor;do kill -0 "$actor";done <"$port_root/dtls-actors"
done
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
traffic_roundtrip 1
traffic_post a shutdown;traffic_closed "$contact";traffic_closed "$answer"
: >"$contact/stop";: >"$answer/stop"
wait "$left";left=;wait "$right";right=
printf 'PASS: initial zero %s emits no SCTP handshake, reciprocates zero, then enables first association over retained DTLS/ICE owners with exact duplex bytes\n' "${RTC_PORT_INITIAL_ZERO-offer}"
