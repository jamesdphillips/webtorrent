for side in a b;do
 cmp "$work/$side/actors" "$work/$side.actors"
 ! cmp -s "$work/$side/channel.ids" "$work/$side.ids"
 ! cmp -s "$work/$side/channel.key" "$work/$side.key"
 pair_record_snapshot "$work/$side/app.metrics" "$work/metrics" 26
 awk -v mode="$expected" -v reset="$expected_reset" '$21==reset&&$26==mode{ok=1}END{exit !ok}' "$work/metrics"
 rm -f "$work/$side/cookie-rejected"
 cp "$work/$side/channel.ids" "$work/$side.new-ids"
 cp "$work/$side/channel.key" "$work/$side.new-key"
 pair_record_snapshot "$work/$side/channel.stats" "$work/stats" 8
 awk '{print $1}' "$work/stats" >"$work/$side.old-received"
done
cat "$work/a.old-wire" >>"$work/b/app.out"
cat "$work/b.old-wire" >>"$work/a/app.out"
for side in a b;do
 other=a;[ "$side" != a ]||other=b
 target_frames=$(($(cat "$work/$side.old-received")+$(cat "$work/$other.old-emitted")))
 until awk -v n="$target_frames" '$1>=n{ok=1}END{exit !ok}' "$work/$side/channel.stats";do pair_pump;done
 pair_state "$side" ESTABLISHED
 cmp "$work/$side/channel.ids" "$work/$side.new-ids";cmp "$work/$side/channel.key" "$work/$side.new-key"
 pair_record_snapshot "$work/$side/app.metrics" "$work/metrics" 26
 awk '$1==0&&$2==0&&$4==0&&$6==0{ok=1}END{exit !ok}' "$work/metrics"
done
[ "$generation" != 2 ]||[ -f "$work/b/cookie-rejected" ]
