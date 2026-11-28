identity_wait(){
 identity_limit=$(($(transport_now "$base/clock")+60000))
 until [ -f "$1/$2" ]&&[ "$(awk 'NR==1{print $1}' "$1/$2")" = "$3" ];do
  kill -0 "$left";kill -0 "$right";[ "$(transport_now "$base/clock")" -lt "$identity_limit" ];sleep .02
 done
}
traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
read -r role <"$contact/dtls-client";sid=0;[ "$role" != no ]||sid=1
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 rtc_restart_snapshot "$peer"
 cp "$restart_root/cert.pem" "$tracker/restart-$peer/cert.pem"
 cp "$restart_root/tls-id" "$tracker/restart-$peer/tls-id"
done
for side in a b;do cp "$base/$side/dtls-actors" "$base/old-actor-$side";done
traffic_roundtrip 1
identity_signal "$contact" 1 identity-offer
traffic_wait "$contact/restart.out.ready"
traffic_roundtrip 2
if [ "${RTC_IDENTITY_SWAP-no}" = yes ];then
 awk '{if(/^a=setup:/)$0="a=setup:active";if(/^a=fingerprint:/)$2=tolower($2);print}' "$contact/restart.out.sdp" >"$answer/restart.in.sdp"
else cp "$contact/restart.out.sdp" "$answer/restart.in.sdp";fi
identity_signal "$answer" 1 remote-offer
traffic_wait "$answer/restart.out.ready"
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";identity_signal "$contact" 1 remote-answer
traffic_wait "$contact/restart.done";traffic_wait "$answer/restart.done"
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 cmp "$restart_root/channel.ids" "$tracker/restart-$peer/channel.ids";cmp "$restart_root/channel.key" "$tracker/restart-$peer/channel.key"
 ! cmp -s "$restart_root/cert.pem" "$tracker/restart-$peer/cert.pem"||exit 1
 ! cmp -s "$restart_root/tls-id" "$tracker/restart-$peer/tls-id"||exit 1
 [ "$(sed -n '4p' "$restart_root/dtls-actors")" = "$(sed -n '4p' "$tracker/restart-$peer/dtls-actors")" ]
 [ "$(sed -n '1p' "$restart_root/dtls-actors")" != "$(sed -n '1p' "$tracker/restart-$peer/dtls-actors")" ]
 [ "$(cat "$restart_root/dtls-generation")" = 1 ];[ ! -f "$restart_root/wire-map/failed" ]
 rtc_restart_retired "$peer"
done
traffic_roundtrip 3
case $RTC_TRAFFIC_CARRIER in tcp|mixed) . "$TRAFFIC_ROOT/ordinary.sh";;esac
if [ "${RTC_IDENTITY_COMBINED-no}" = yes ];then . "$TRAFFIC_ROOT/combined.sh";fi
if [ "${RTC_IDENTITY_SWAP-no}" = yes ];then
 old_sid=$sid;read -r role <"$contact/dtls-client";sid=0;[ "$role" != no ]||sid=1
 [ "$sid" != "$old_sid" ]
 traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
 traffic_roundtrip 9
fi
traffic_post a shutdown;traffic_closed "$contact";traffic_closed "$answer"
: >"$contact/stop";: >"$answer/stop"
wait "$left";left=;wait "$right";right=
printf 'PASS: SDP identities replace DTLS over fresh ICE paths or retained TCP, preserving SCTP/reactor/channels and exact binary messages\n'
