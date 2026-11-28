decline_deadline=$(($(transport_now "$base/clock")+15000))
until [ -f "$contact/owner.status" ]&&[ -f "$answer/owner.status" ];do
 [ "$(transport_now "$base/clock")" -lt "$decline_deadline" ]||{ printf 'FAIL: disabled stream setup did not terminate promptly\n' >&2;exit 1; }
 sleep .02
done
for side in a b;do
 [ "$(cat "$base/$side/owner.status")" = 1 ]
 grep -q '^webtorrent: SCTP association is disabled$' "$base/$side.log"
 [ ! -f "$base/$side/transport.ready" ]
done
result=0;wait "$left"||result=$?;left=;[ "$result" = 1 ]
result=0;wait "$right"||result=$?;right=;[ "$result" = 1 ]
printf 'PASS: byte-stream wrappers reject initial zero %s promptly with owned child cleanup\n' "${RTC_PORT_INITIAL_ZERO-offer}"
