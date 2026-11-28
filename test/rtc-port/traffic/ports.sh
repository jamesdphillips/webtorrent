for bad in 01 65536 nope -1 5000;do
 rm -f "$contact/restart.rejected"
 port_signal "$contact" 99 port "$bad"
 port_wait "$contact" restart.rejected 99
 [ "$(cat "$contact/restart.rejected")" = '99 invalid-port' ]&&[ ! -d "$contact/restart99" ]||exit 1
 cmp "$contact/channel.ids" "$tracker/restart-client/channel.ids";cmp "$contact/channel.key" "$tracker/restart-client/channel.key"
done
for generation in 1 2 3;do
 offerer=$contact;receiver=$answer;port=6001
 if [ "$generation" = 2 ];then offerer=$answer;receiver=$contact;port=0;fi
 cp "$offerer/channel.ids" "$base/offer-$generation.ids";cp "$offerer/channel.key" "$base/offer-$generation.key"
 port_signal "$offerer" "$generation" port "$port"
 port_wait "$offerer" restart.out.ready "$generation"
 [ "$(sed -n 's/^a=sctp-port://p' "$offerer/restart.out.sdp")" = "$port" ]
 cp "$offerer/restart.out.sdp" "$receiver/restart.in.sdp"
 port_signal "$receiver" "$generation" remote-offer
 port_wait "$receiver" restart.out.ready "$generation"
 if [ "$generation" != 3 ];then
  bad_port=5000;[ "$generation" != 2 ]||bad_port=1
  rm -f "$offerer/restart.rejected"
  awk -v n="$bad_port" '{if(/^a=sctp-port:/)$0="a=sctp-port:"n;print}' "$receiver/restart.out.sdp" >"$offerer/restart.in.sdp"
  port_signal "$offerer" "$generation" remote-answer
  port_wait "$offerer" restart.rejected "$generation"
  [ "$(cat "$offerer/restart.rejected")" = "$generation invalid-answer" ]
  [ "$(cat "$offerer/restart$generation/local-port")" = "$port" ]
  cmp "$offerer/channel.ids" "$base/offer-$generation.ids";cmp "$offerer/channel.key" "$base/offer-$generation.key"
 fi
 cp "$receiver/restart.out.sdp" "$offerer/restart.in.sdp"
 port_signal "$offerer" "$generation" remote-answer
 if [ "$generation" != 3 ];then traffic_notice a CLOSE "$base/empty";traffic_notice b CLOSE "$base/empty";fi
 port_wait "$contact" restart.done "$generation";port_wait "$answer" restart.done "$generation"
 for peer in client answer;do
  restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
  rtc_restart_retained "$peer"
  for file in dtls-actors selected active-bases ufrag password dtls-base dtls-connection;do cmp "$restart_root/$file" "$tracker/restart-$peer/$file";done
 done
 if [ "$generation" = 2 ];then
  for port_root in "$contact" "$answer";do
   [ "$(cat "$port_root/sctp")" = '0 65536' ]&&[ -f "$port_root/sctp-disabled" ]||exit 1
   mkdir "$port_root/stream";: >"$port_root/stream/shutdown-complete"
  done
  traffic_reject a open "$sid" - -
 else
  [ "$(cat "$contact/sctp")" = '5001 65536' ]&&[ "$(cat "$answer/sctp")" = '6001 65536' ]||exit 1
  traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
  traffic_roundtrip "$((generation+1))"
 fi
 printf 'PASS: SDP port generation %s (%s), retained DTLS/reactor/socket owners and ICE path\n' "$generation" "$port"
done
. "$TRAFFIC_ROOT/ice.sh"
traffic_post a shutdown;traffic_closed "$contact";traffic_closed "$answer"
: >"$contact/stop";: >"$answer/stop"
wait "$left";left=;wait "$right";right=
printf 'PASS: negotiated replacement, zero closure and same-port reopening with exact binary payloads\n'
