limit_idle() {
 until awk '$2==0&&$8==0&&$9==0{ok=1}END{exit !ok}' "$work/$1/app.metrics";do pair_pump;done
}
limit_payload() {
 awk -v n="$1" 'BEGIN{for(i=0;i<n;i++)printf "%c",i%256}' >"$2"
}
limit_send() {
 limit_payload "$3" "$work/limit-payload"
 limit_hex=$(od -An -v -tx1 "$work/limit-payload"|tr -d ' \n')
 pair_command "$1" send 0 53 "$limit_hex"
 pair_notice "$2" MESSAGE "$work/limit-payload"
 limit_idle "$1"
}
limit_idata=1;[ "$CHANNEL_INTERLEAVING" != no ]||limit_idata=0
for side in a b;do
 pair_record_snapshot "$work/$side/app.metrics" "$work/metrics" 26
 awk -v n="$limit_idata" 'NF>=26&&$26==n{ok=1}END{exit !ok}' "$work/metrics"
 limit_idle "$side"
 cp "$work/$side/channel.ids" "$work/$side.ids"
 pair_record_snapshot "$work/$side/channel.stats" "$work/stats" 8
 awk '{print $8}' "$work/stats" >"$work/$side.tag"
done
for bad in 0 00 00128 -1 +1 1.5 65537 999999999999999999999 nope;do pair_reject a peer-limit "$bad";done
pair_command a peer-limit 128
pair_command a peer-limit-ready
limit_payload 129 "$work/too-large"
limit_hex=$(od -An -v -tx1 "$work/too-large"|tr -d ' \n')
pair_reject a send 0 53 "$limit_hex"
limit_send a b 128
# The opposite direction keeps its own1024-byte limit.
limit_send b a 1024
pair_command a peer-limit 1024
: >"$work/a/hold"
limit_payload 512 "$work/held"
limit_hex=$(od -An -v -tx1 "$work/held"|tr -d ' \n')
pair_command a send 0 53 "$limit_hex"
pair_command a peer-limit 64
pair_reject a peer-limit-ready
limit_payload 65 "$work/too-large"
limit_hex=$(od -An -v -tx1 "$work/too-large"|tr -d ' \n')
pair_reject a send 0 53 "$limit_hex"
rm "$work/a/hold"
pair_notice b MESSAGE "$work/held"
limit_idle a
pair_command a peer-limit-ready
# Readiness permits in-flight messages that already fit the new bound.
: >"$work/a/hold"
limit_payload 64 "$work/small"
limit_hex=$(od -An -v -tx1 "$work/small"|tr -d ' \n')
pair_command a send 0 53 "$limit_hex"
pair_command a peer-limit-ready
rm "$work/a/hold"
pair_notice b MESSAGE "$work/small"
limit_idle a
pair_command a peer-limit 1024
limit_send a b 1024
pair_reject a peer-limit-ready 1
for side in a b;do
 cmp "$work/$side/channel.ids" "$work/$side.ids"
 pair_record_snapshot "$work/$side/channel.stats" "$work/stats" 8
 [ "$(awk '{print $8}' "$work/stats")" = "$(cat "$work/$side.tag")" ]
 pair_state "$side" ESTABLISHED
done
pair_command a peer-limit 512
printf 'PASS: live directional peer limits, pending oversized-message drain, admission, malformed controls and unchanged association\n'
