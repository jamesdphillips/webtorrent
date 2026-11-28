traffic_wait "$contact/channel-established";traffic_wait "$answer/channel-established"
media_signal "$contact" 1 remove;traffic_wait "$contact/restart.out.ready"
started=$(transport_now "$base/clock")
traffic_wait "$contact/media-closed"
wait "$left";left=
elapsed=$(($(transport_now "$base/clock")-started))
[ "$elapsed" -ge 49000 ];[ "$elapsed" -lt 65000 ]
[ "$(cat "$contact/restart.failed")" = '1 media-answer-timeout' ]
[ ! -f "$contact/media-negotiated" ];[ ! -f "$contact/media-pending" ]
: >"$answer/stop";wait "$right";right=
printf 'PASS: unanswered removal closes the local media owner after the existing 50-second answer deadline\n'
