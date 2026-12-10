. "$REBIND_TEST_ROOT/pressure.sh"
for side in a b;do cp "$work/$side/actors" "$work/$side.actors";done
pair_command a open 0 - -
pair_notice a OPEN "$work/empty";pair_notice b OPEN "$work/empty"
pair_command a send 0 53 "$hex";pair_notice b MESSAGE "$work/payload"
for generation in 1 2;do
 pair_reject a retire;pair_reject a rebind 6001 6002 512
 [ "$generation" != 1 ]||rebind_pressure_fill
 pair_command a shutdown
 pair_state a CLOSED;pair_state b CLOSED
 for side in a b;do
  cp "$work/$side/wire" "$work/$side.old-wire"
  cp "$work/$side/channel.ids" "$work/$side.ids";cp "$work/$side/channel.key" "$work/$side.key"
  od -An -v -tu1 "$work/$side.old-wire"|awk -f "$REBIND_TEST_ROOT/frames.awk" >"$work/$side.old-emitted"
 done
 pair_command a retire
 if [ "$generation" = 1 ];then rebind_pressure_close;else pair_command b retire;fi
 pair_command a retire;pair_command b retire
 pair_reject a rebind 6001 6002 512
 pair_notice a CLOSE "$work/empty";pair_notice b CLOSE "$work/empty"
 for invalid in '0 6002 512' '6001 0 512' '65536 6002 512' '6001 6002 0' '6001 6002 65537' '01 6002 512' '1.5 6002 512' 'nope 6002 512';do
  pair_reject a rebind $invalid
  cmp "$work/a/channel.ids" "$work/a.ids";cmp "$work/a/channel.key" "$work/a.key"
 done
 for side in a b;do
  pair_record_snapshot "$work/$side/app.metrics" "$work/metrics" 26
  awk '$1==0&&$2==0&&$4==0&&$6==0&&$8==0{ok=1}END{exit !ok}' "$work/metrics"
 done
 wire_before=$(wc -c <"$work/a/wire")
 pair_command b rebind 6002 6001 512
 pair_command a rebind 6001 6002 512
 pair_state a ESTABLISHED;pair_state b ESTABLISHED
 od -An -j "$((wire_before+4))" -N4 -tu1 "$work/a/wire" |awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{exit !(n==4&&b[1]*256+b[2]==6001&&b[3]*256+b[4]==6002)}'
 . "$REBIND_TEST_ROOT/replay.sh"
 pair_command a open 0 - -
 pair_notice a OPEN "$work/empty";pair_notice b OPEN "$work/empty"
 awk 'BEGIN{for(i=0;i<512;i++)printf "%c",i%256}' >"$work/new-payload"
 new_hex=$(od -An -v -tx1 "$work/new-payload"|tr -d ' \n')
 pair_command a send 0 53 "$new_hex";pair_notice b MESSAGE "$work/new-payload"
 pair_command b send 0 53 "$new_hex";pair_notice a MESSAGE "$work/new-payload"
 pair_reject a send 0 53 "${new_hex}00"
done
pair_command b shutdown
pair_state a CLOSED;pair_state b CLOSED
for side in a b;do : >"$work/$side/stop";done
wait "$left";left=;wait "$right";right=
printf 'PASS: two association generations, changed and reused ports, fresh IDs/keys, stale replay rejection, same actors, monotonic inbox, binary duplex bytes and shutdown (%s,%s)\n' "$peer_shell" "$CHANNEL_INTERLEAVING"
