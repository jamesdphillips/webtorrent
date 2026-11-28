traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
read -r client_role <"$contact/dtls-client"
case $client_role in yes) sid=0;;no) sid=1;;*) exit 1;;esac
traffic_post a open "$sid" - -
traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 rtc_restart_snapshot "$peer"
 for file in selected active-bases ufrag password dtls-base dtls-connection;do cp "$restart_root/$file" "$tracker/restart-$peer/$file";done
done
traffic_roundtrip 1
traffic_post a shutdown
traffic_closed "$contact";traffic_closed "$answer"
traffic_post a retire;traffic_post b retire
traffic_notice a CLOSE "$base/empty";traffic_notice b CLOSE "$base/empty"
traffic_post b rebind 6002 6001 512
traffic_post a rebind 6001 6002 512
traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
[ "$(cat "$contact/sctp")" = '6002 512' ]&&[ "$(cat "$answer/sctp")" = '6001 512' ]
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 rtc_restart_retained "$peer"
 for file in dtls-actors selected active-bases ufrag password dtls-base dtls-connection;do cmp "$restart_root/$file" "$tracker/restart-$peer/$file";done
 ! cmp -s "$restart_root/channel.ids" "$tracker/restart-$peer/channel.ids"
 ! cmp -s "$restart_root/channel.key" "$tracker/restart-$peer/channel.key"
 [ ! -f "$restart_root/wire-map/failed" ]
done
traffic_post a open "$sid" - -
traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
traffic_roundtrip 2
traffic_post a shutdown
traffic_closed "$contact";traffic_closed "$answer"
: >"$contact/stop";: >"$answer/stop"
wait "$left";left=;wait "$right";right=
printf 'PASS: fresh SCTP ports/IDs/key over retained live native DTLS, reactor/socket owners and ICE path; exact duplex bytes and CLOSED endpoints\n'
