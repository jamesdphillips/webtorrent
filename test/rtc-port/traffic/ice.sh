if [ "${RTC_PORT_ICE_ZERO-no}" = yes ];then
 . "$TRAFFIC_ROOT/ice-zero.sh"
else
for side in a b;do cp "$base/$side/channel.ids" "$base/$side.before-ice.ids";cp "$base/$side/channel.key" "$base/$side.before-ice.key";done
port_signal "$contact" 4 offer 6002
port_wait "$contact" restart.out.ready 4
[ "$(sed -n 's/^a=sctp-port://p' "$contact/restart.out.sdp")" = 6002 ]
traffic_roundtrip 5
cp "$contact/restart.out.sdp" "$answer/restart.in.sdp";port_signal "$answer" 4 remote-offer
port_wait "$answer" restart.out.ready 4
[ "$(sed -n 's/^a=sctp-port://p' "$answer/restart.out.sdp")" = 5002 ]
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";port_signal "$contact" 4 remote-answer
traffic_notice a CLOSE "$base/empty";traffic_notice b CLOSE "$base/empty"
port_wait "$contact" restart.done 4 240000;port_wait "$answer" restart.done 4 240000
[ "$(cat "$contact/sctp")" = '5002 65536' ]&&[ "$(cat "$answer/sctp")" = '6002 65536' ]||exit 1
for peer in client answer;do
 side=a;restart_root=$contact;[ "$peer" != answer ]||{ side=b;restart_root=$answer; }
 cmp "$restart_root/dtls-actors" "$tracker/restart-$peer/dtls-actors"
 ! cmp -s "$restart_root/channel.ids" "$base/$side.before-ice.ids"||exit 1
 ! cmp -s "$restart_root/channel.key" "$base/$side.before-ice.key"||exit 1
 ! cmp -s "$restart_root/ufrag" "$tracker/restart-$peer/ufrag"||exit 1
 ! cmp -s "$restart_root/password" "$tracker/restart-$peer/password"||exit 1
 rtc_restart_retired "$peer"
done
case $RTC_TRAFFIC_CARRIER in tcp) rtc_tcp_path;;mixed) rtc_tcp_selected;;esac
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
traffic_roundtrip 6
printf 'PASS: combined ICE and SCTP-port restart replaces carriers and SCTP identity while retaining DTLS/reactor and retiring old owners\n'
fi
