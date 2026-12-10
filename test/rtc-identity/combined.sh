serial=2
for identity_port in 6001 0 6001;do
 serial=$((serial+1))
 for side in a b;do
  cp "$base/$side/channel.ids" "$base/$side.before-$serial.ids"
  cp "$base/$side/channel.key" "$base/$side.before-$serial.key"
 done
 identity_signal "$contact" "$serial" identity-offer "$identity_port"
 identity_wait "$contact" restart.out.ready "$serial"
 cp "$contact/restart.out.sdp" "$answer/restart.in.sdp";identity_signal "$answer" "$serial" remote-offer
 identity_wait "$answer" restart.out.ready "$serial"
 cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";identity_signal "$contact" "$serial" remote-answer
 if [ "$serial" != 5 ];then traffic_notice a CLOSE "$base/empty";traffic_notice b CLOSE "$base/empty";fi
 identity_wait "$contact" restart.done "$serial";identity_wait "$answer" restart.done "$serial"
 for side in a b;do
  [ ! -f "$base/$side/wire-map/failed" ]
  [ "$(sed -n '4p' "$base/$side/dtls-actors")" = "$(sed -n '4p' "$base/old-actor-$side")" ]
 done
 if [ "$identity_port" = 0 ];then
  for side in a b;do
   [ "$(cat "$base/$side/sctp")" = '0 65536' ];[ -f "$base/$side/sctp-disabled" ]
   rtc_record_snapshot "$base/$side/channel.stats" "$base/$side/test-channel.stats" 8 rtc_snapshot_pump||exit 1
   awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$base/$side/test-channel.stats"
  done
  traffic_reject a open "$sid" - -
 else
  [ "$(cat "$contact/sctp")" = '5001 65536' ];[ "$(cat "$answer/sctp")" = '6001 65536' ]
  for side in a b;do
   [ ! -f "$base/$side/sctp-disabled" ]
   ! cmp -s "$base/$side/channel.ids" "$base/$side.before-$serial.ids"||exit 1
   ! cmp -s "$base/$side/channel.key" "$base/$side.before-$serial.key"||exit 1
  done
  read -r role <"$contact/dtls-client";sid=0;[ "$role" != no ]||sid=1
  traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
  traffic_roundtrip "$((serial+3))"
 fi
done
printf 'PASS: combined DTLS identity and SCTP-port replacement, zero closure and same-port reactivation over new nominated paths\n'
