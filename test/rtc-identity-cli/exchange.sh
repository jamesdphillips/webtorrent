. "$project/test/rtc-tcp-restart.sh"
wait_file "$tracker/identity-pause" "$identity_relay"||return 1
[ "$(cat "$tracker/identity-pause")" = 32768 ]||return 1
native_download=${contact%/rtc/*}
wait_file "$native_download/pieces/0" "$client"||return 1
[ "$(wc -c <"$native_download/pieces/0")" -eq 32768 ]||return 1
dd if="$seed_root/payload" bs=1 count=32768 of="$tracker/verified-prefix" 2>/dev/null||return 1
cmp "$tracker/verified-prefix" "$native_download/pieces/0"||return 1
printf '%s\n' "$(transport_now "$base/clock")" >"$tracker/identity-before"
for side in client answer;do
 restart_root=$contact;[ "$side" != answer ]||restart_root=$answer
 rtc_restart_snapshot "$side"||return 1
 cp "$restart_root/cert.pem" "$tracker/restart-$side/cert.pem"||return 1
 cp "$restart_root/channel.stats" "$tracker/restart-$side/stats"||return 1
done
rtc_restart_signal "$contact" identity-offer||return 1
wait_file "$contact/restart.out.ready" "$client"||return 1
cp "$contact/restart.out.sdp" "$answer/restart.in.sdp"&&rtc_restart_signal "$answer" remote-offer||return 1
wait_file "$answer/restart.out.ready" "$answerer"||return 1
cp "$answer/restart.out.sdp" "$contact/restart.in.sdp"&&rtc_restart_signal "$contact" remote-answer||return 1
for side in client answer;do
 restart_root=$contact;[ "$side" != answer ]||restart_root=$answer
 rtc_restart_wait||return 1
 for file in channel.ids channel.key;do cmp "$restart_root/$file" "$tracker/restart-$side/$file"||return 1;done
 [ "$(sed -n '4p' "$restart_root/dtls-actors")" = "$(sed -n '4p' "$tracker/restart-$side/dtls-actors")" ]||return 1
 [ "$(sed -n '1p' "$restart_root/dtls-actors")" != "$(sed -n '1p' "$tracker/restart-$side/dtls-actors")" ]||return 1
 ! cmp -s "$restart_root/cert.pem" "$tracker/restart-$side/cert.pem"||return 1
 [ "$(cat "$restart_root/dtls-generation")" = 1 ]&&[ ! -f "$restart_root/wire-map/failed" ]||return 1
 cp "$restart_root/dtls-actors" "$tracker/restart-$side/new-actors"||return 1
 cp "$restart_root/cert.pem" "$tracker/restart-$side/new-cert.pem"||return 1
 cp "$restart_root/channel.stats" "$tracker/restart-$side/new-stats"||return 1
 rtc_restart_retired "$side"||return 1
done
rtc_tcp_selected||return 1
printf '%s\n' "$(transport_now "$base/clock")" >"$tracker/identity-after"
: >"$tracker/identity-resume"
printf 'PASS: verified32768-byte CLI piece before DTLS identity/ICE change; SCTP/reactor retained; remaining7232 bytes released afterward\n'
