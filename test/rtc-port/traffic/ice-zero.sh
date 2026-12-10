for side in a b;do cp "$base/$side/channel.ids" "$base/$side.before-ice.ids";cp "$base/$side/channel.key" "$base/$side.before-ice.key";done
port_signal "$contact" 4 offer 0
port_wait "$contact" restart.out.ready 4
[ "$(sed -n 's/^a=sctp-port://p' "$contact/restart.out.sdp")" = 0 ]
traffic_roundtrip 5
cp "$contact/restart.out.sdp" "$answer/restart.in.sdp";port_signal "$answer" 4 remote-offer
port_wait "$answer" restart.out.ready 4
[ "$(sed -n 's/^a=sctp-port://p' "$answer/restart.out.sdp")" = 0 ]
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";port_signal "$contact" 4 remote-answer
traffic_notice a CLOSE "$base/empty";traffic_notice b CLOSE "$base/empty"
port_wait "$contact" restart.done 4 240000;port_wait "$answer" restart.done 4 240000
for peer in client answer;do
 side=a;restart_root=$contact;[ "$peer" != answer ]||{ side=b;restart_root=$answer; }
 [ "$(cat "$restart_root/sctp")" = '0 65536' ]&&[ -f "$restart_root/sctp-disabled" ]||exit 1
 rtc_record_snapshot "$restart_root/channel.stats" "$restart_root/test-channel.stats" 8 rtc_snapshot_pump||exit 1
 awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$restart_root/test-channel.stats"
 cmp "$restart_root/dtls-actors" "$tracker/restart-$peer/dtls-actors"
 cmp "$restart_root/channel.ids" "$base/$side.before-ice.ids";cmp "$restart_root/channel.key" "$base/$side.before-ice.key"
 ! cmp -s "$restart_root/ufrag" "$tracker/restart-$peer/ufrag"||exit 1
 ! cmp -s "$restart_root/password" "$tracker/restart-$peer/password"||exit 1
 rtc_restart_retired "$peer"
done
rtc_tcp_selected
port_signal "$contact" 5 port 6001;port_wait "$contact" restart.out.ready 5
cp "$contact/restart.out.sdp" "$answer/restart.in.sdp";port_signal "$answer" 5 remote-offer
port_wait "$answer" restart.out.ready 5
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";port_signal "$contact" 5 remote-answer
port_wait "$contact" restart.done 5;port_wait "$answer" restart.done 5
[ "$(cat "$contact/sctp")" = '5001 65536' ]&&[ "$(cat "$answer/sctp")" = '6001 65536' ]||exit 1
for side in a b;do
 [ ! -f "$base/$side/sctp-disabled" ]
 ! cmp -s "$base/$side/channel.ids" "$base/$side.before-ice.ids"||exit 1
 ! cmp -s "$base/$side/channel.key" "$base/$side.before-ice.key"||exit 1
done
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
traffic_roundtrip 6
printf 'PASS: combined ICE/zero-port closure retains DTLS, replaces carriers while disabled, then reopens SCTP on the nominated path\n'
