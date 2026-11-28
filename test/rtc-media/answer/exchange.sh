traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
read -r role <"$contact/dtls-client";sid=0;[ "$role" != no ]||sid=1
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
traffic_roundtrip 1
cp "$contact/dtls-actors" "$base/a.old-actors"
media_signal "$contact" 1 "${RTC_MEDIA_OFFER_KIND-update}";traffic_wait "$contact/restart.out.ready"
awk '
 /^o=/{$3++;print;next}
 /^m=/{print "m=application 0",$3,$4;next}
 /^v=/||/^s=/||/^t=/{print}
' "$answer/answer.sdp" >"$contact/restart.in.sdp"
media_signal "$contact" 1 remote-answer
wait "$left";left=
[ -f "$contact/media-negotiated" ];[ -f "$contact/media-closed" ];[ "$(cat "$contact/restart.done")" = 1 ]
find "$contact" -type f \( -name owner-pid -o -name worker-pid -o -name actors -o -name dtls-actors -o -name manager-pid \) >"$base/a.pid-files"
while read -r file;do
 while read -r actor;do [ -z "$actor" ]||! kill -0 "$actor" 2>/dev/null||exit 1;done <"$file"
done <"$base/a.pid-files"
: >"$answer/stop";wait "$right";right=
printf 'PASS: rejected answer to %s offer stops existing SCTP/DTLS and pending ICE owners\n' "${RTC_MEDIA_OFFER_KIND-update}"
