traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
read -r client_role <"$contact/dtls-client";sid=0;[ "$client_role" != no ]||sid=1
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
for side in a b;do
 mkdir "$base/old-$side"
 for file in dtls-actors channel.ids channel.key selected active-bases ufrag password dtls-base dtls-connection;do cp "$base/$side/$file" "$base/old-$side/$file";done
done
traffic_roundtrip 1
for generation in 1 2;do
 [ "$generation" != 2 ]||. "$TRAFFIC_ROOT/identity.sh"
 for side in a b;do
  : >"$base/$side/hold-old-data"
  cp "$base/$side/dtls-actors" "$base/old-$side/previous-actors"
 done
 traffic_post a send "$sid" 53 "$hex";traffic_post b send "$sid" 53 "$hex"
 for side in a b;do
  rtc_record_snapshot "$base/$side/channel.stats" "$base/old-$side/flight-before$generation.stats" 8 rtc_snapshot_pump||exit 1
  awk '$6>0{ok=1}END{exit !ok}' "$base/old-$side/flight-before$generation.stats"
 done
 for side in a b;do
  traffic_wait "$base/$side/old-data-dropped"
  drop_deadline=$(($(transport_now "$base/clock")+15000))
  until [ "$(tail -n 1 "$base/$side/old-data-dropped"|cut -d' ' -f1)" = "$((generation-1))" ];do
   kill -0 "$left";kill -0 "$right";[ "$(transport_now "$base/clock")" -lt "$drop_deadline" ];sleep .02
  done
  rtc_record_snapshot "$base/$side/channel.stats" "$base/old-$side/flight$generation.stats" 8 rtc_snapshot_pump||exit 1
  awk '$6>0{ok=1}END{exit !ok}' "$base/old-$side/flight$generation.stats"
  role=$(cat "$base/$side/dtls-client")
  if [ "$generation" = 2 ];then if [ "$role" = yes ];then role=no;else role=yes;fi;fi
  printf '%s\n' "$role" >"$base/$side/rotate.request"
 done
 handoff_deadline=$(($(transport_now "$base/clock")+60000))
 for side in a b;do
  until [ -f "$base/$side/dtls-generation" ]&&[ "$(cat "$base/$side/dtls-generation")" = "$generation" ];do
   kill -0 "$left";kill -0 "$right";[ "$(transport_now "$base/clock")" -lt "$handoff_deadline" ];sleep .02
  done
 done
 for side in a b;do
  for file in channel.ids channel.key selected active-bases ufrag password dtls-base dtls-connection;do cmp "$base/$side/$file" "$base/old-$side/$file";done
  old_channel=$(sed -n '4p' "$base/old-$side/previous-actors");new_channel=$(sed -n '4p' "$base/$side/dtls-actors")
  [ "$old_channel" = "$new_channel" ]
  old_client=$(sed -n '1p' "$base/old-$side/previous-actors");new_client=$(sed -n '1p' "$base/$side/dtls-actors")
  [ "$old_client" != "$new_client" ]
  [ "$(cat "$base/$side/dtls-retired$generation/client.status")" = 0 ]
 done
 traffic_notice a MESSAGE "$base/payload";traffic_notice b MESSAGE "$base/payload"
 traffic_roundtrip "$((generation+1))"
 for side in a b;do [ ! -f "$base/$side/wire-map/failed" ];done
 if [ "$generation" = 2 ];then
  sid=$((1-sid))
  traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
  traffic_roundtrip 4
 fi
done
traffic_post a shutdown;traffic_closed "$contact";traffic_closed "$answer"
: >"$contact/stop";: >"$answer/stop"
wait "$left";left=;wait "$right";right=
printf 'PASS: two native DTLS handoffs retain SCTP/reactor/TCP/ICE, recover dropped accepted messages, reload certificates, reset wire mapping and change DCEP parity after role flip\n'
