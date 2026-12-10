traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
read -r role <"$contact/dtls-client";sid=0;[ "$role" != no ]||sid=1
traffic_post a open "$sid" - -;traffic_notice a OPEN "$base/empty";traffic_notice b OPEN "$base/empty"
traffic_roundtrip 1
for side in a b;do cp "$base/$side/dtls-actors" "$base/$side.old-actors";done
media_signal "$contact" 1 remove;traffic_wait "$contact/restart.out.ready"
grep -q '^m=application 0 ' "$contact/restart.out.sdp"
grep -q '^a=mid:0$' "$contact/restart.out.sdp"
cp "$answer/answer.sdp" "$contact/restart.in.sdp";media_signal "$contact" 1 remote-answer
traffic_wait "$contact/restart.rejected";[ "$(cat "$contact/restart.rejected")" = '1 invalid-answer' ]
[ -f "$contact/media-pending" ];[ ! -f "$contact/media-rejected" ]
rtc_record_snapshot "$contact/channel.stats" "$base/pending.stats" 8 rtc_snapshot_pump||exit 1
sleep .2
rtc_record_snapshot "$contact/channel.stats" "$base/pending-later.stats" 8 rtc_snapshot_pump||exit 1
cmp "$base/pending.stats" "$base/pending-later.stats"
sed 's/^a=mid:.*/a=mid:wrong/' "$contact/restart.out.sdp" >"$answer/restart.in.sdp"
media_signal "$answer" 1 remote-offer;traffic_wait "$answer/restart.rejected"
[ "$(cat "$answer/restart.rejected")" = '1 invalid-offer' ];[ ! -f "$answer/media-rejected" ]
sed '/^a=mid:/d' "$contact/restart.out.sdp" >"$answer/restart.in.sdp";media_signal "$answer" 1 remote-offer
traffic_wait "$answer/restart.out.ready";grep -q '^m=application 0 ' "$answer/restart.out.sdp"
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp";media_signal "$contact" 1 remote-answer
wait "$left";left=;wait "$right";right=
for side in a b;do
 [ -f "$base/$side/media-negotiated" ];[ -f "$base/$side/media-closed" ]
 [ "$(cat "$base/$side/restart.done")" = 1 ]
 while read -r actor;do [ -z "$actor" ]||! kill -0 "$actor" 2>/dev/null||exit 1;done <"$base/$side.old-actors"
done
for side in a b;do
 find "$base/$side" -type f \( -name owner-pid -o -name worker-pid -o -name actors \) >"$base/$side.pid-files"
 while read -r file;do
  while read -r actor;do [ -z "$actor" ]||! kill -0 "$actor" 2>/dev/null||exit 1;done <"$file"
 done <"$base/$side.pid-files"
done
printf 'PASS: minimal zero-port media negotiation stops SCTP/DTLS and socket owners; positive answer rejected; pending media remains frozen\n'
