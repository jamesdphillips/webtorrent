. "$EARLY_RESTART_ROOT/hooks.sh"
traffic_wait "$contact/channel-established"
traffic_wait "$answer/channel-established"
read -r client_role <"$contact/dtls-client"
case $client_role in yes) sid=0;;no) sid=1;;*) exit 1;;esac
traffic_post a open "$sid" - -
traffic_notice a OPEN "$base/empty"
traffic_notice b OPEN "$base/empty"
if [ "$RTC_TRAFFIC_CARRIER" = mixed ];then rtc_mixed_path;fi
traffic_roundtrip 1
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 rtc_restart_snapshot "$peer"
done
rtc_restart_signal "$contact" offer
traffic_wait "$contact/restart.out.ready"
[ "$(cat "$contact/restart.out.meta")" = '1 offer' ]
rtc_restart_sdp "$contact/offer.sdp" "$contact/restart.out.sdp"
traffic_unchanged
traffic_roundtrip 2
early_restart_offer
traffic_sdp_forward "$contact/restart.out.sdp" "$answer/restart.in.sdp"
rtc_restart_signal "$answer" remote-offer
traffic_wait "$answer/restart.out.ready"
[ "$(cat "$answer/restart.out.meta")" = '1 answer' ]
rtc_restart_sdp "$answer/answer.sdp" "$answer/restart.out.sdp"
next_ufrag=$(sed -n 's/^a=ice-ufrag://p' "$contact/restart.out.sdp")
limit=$(($(transport_now "$base/clock")+180000))
until [ "$(cat "$answer/ufrag")" = "$next_ufrag" ];do
 kill -0 "$left";kill -0 "$right"
 [ "$(transport_now "$base/clock")" -lt "$limit" ];sleep .02
done
[ ! -f "$contact/restart.done" ]&&[ ! -f "$answer/restart.done" ]||exit 1
traffic_unchanged
traffic_roundtrip 3
early_restart_answer
traffic_unchanged
traffic_sdp_forward "$base/answer-dns.sdp" "$contact/restart.in.sdp"
rtc_restart_signal "$contact" remote-answer
early_restart_checking
for peer in client answer;do
 restart_root=$contact;[ "$peer" != answer ]||restart_root=$answer
 rtc_restart_wait
 rtc_restart_association "$peer"
 rtc_restart_retired "$peer"
done
case $RTC_TRAFFIC_CARRIER in tcp) rtc_tcp_path;;mixed) rtc_tcp_selected;;esac
traffic_roundtrip 4
restart_probe_close
traffic_peer_limits
traffic_post a shutdown
traffic_closed "$contact"
traffic_closed "$answer"
: >"$contact/stop";: >"$answer/stop"
wait "$left";left=
wait "$right";right=
printf 'PASS: exact duplex application bytes before, during asymmetric ICE restart checks and after nomination; unchanged DTLS/SCTP identity, old owners retired and graceful SCTP shutdown\n'
