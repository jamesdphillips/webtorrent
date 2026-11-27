printf '5000 512\n' >"$work/a/sctp.next";mv "$work/a/sctp.next" "$work/a/sctp"
printf '512\n' >"$work/a/limit.next";mv "$work/a/limit.next" "$work/a/limit.request"
stream_wait_file "$work/a/limit.applied"
cat "$work/payload" >&3
: >"$work/sent-bytes"
: >"$work/from-stream"
transfer_deadline=$(($(transport_now "$work/clock")+5000))
while [ "$(wc -c <"$work/from-stream")" -lt 4096 ];do
 if [ "$(transport_now "$work/clock")" -ge "$transfer_deadline" ];then
  printf 'FAIL: stream did not honor the lowered peer message limit\n' >&2
  [ ! -f "$work/a/stream/input" ]||wc -c "$work/a/stream/input" >&2
  cp "$work/a/app.status" "$work/blocked-status";exit 1
 fi
 read -r notice_serial <"$work/b/notice"
 notice_path=$work/b/messages/$(((notice_serial-1)%64))
 if [ -f "$notice_path.ready" ];then
  read -r number kind stream_id ppid count label protocol <"$notice_path.meta"
  [ "$number" = "$notice_serial" ]&&[ "$kind" = MESSAGE ]&&[ "$stream_id" = 1 ]&&[ "$ppid" = 53 ]&&[ "$count" -gt 0 ]&&[ "$count" -le 512 ]||exit 1
  [ "$(wc -c <"$notice_path.data")" -eq "$count" ]
  cat "$notice_path.data" >>"$work/from-stream"
  rm "$notice_path.ready" "$notice_path.meta" "$notice_path.data"
  pair_command b consume "$notice_serial"
  printf '%s\n' "$((notice_serial+1))" >"$work/b/notice"
 fi
 pair_pump
done
cmp "$work/payload" "$work/from-stream"
pair_command b close 1;pair_notice b CLOSE "$work/empty" 1
stream_wait_file "$work/a/stream/shutdown-complete"
pair_state a CLOSED;pair_state b CLOSED
: >"$work/a/stream/stop";wait "$adapter";adapter=
wait "$sink";sink=
[ ! -s "$work/received" ]
[ "$(cat "$work/a/stream-input.status")" -eq 143 ]
for side in a b;do : >"$work/$side/stop";done
wait "$left";left=;wait "$right";right=
printf 'PASS: buffered4096-byte input survives live512-byte peer limit, bounded messages, exact bytes and shutdown (%s,%s)\n' "$peer_shell" "$CHANNEL_INTERLEAVING"
