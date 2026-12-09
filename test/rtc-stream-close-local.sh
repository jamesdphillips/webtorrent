# Local release must reset the channel before closing its association.
local_ready() {
 read -r local_serial <"$work/b/notice"
 local_path=$work/b/messages/$(((local_serial-1)%64))
 until [ -f "$local_path.ready" ];do
  if awk '$7=="CLOSED"{ok=1}END{exit !ok}' "$work/a/channel.stats";then
   printf 'FAIL: association closed before peer CLOSE notice\n' >&2;return 1
  fi
  pair_pump
 done
}
paused=$(sed -n '2p' "$work/a/stream/actors");kill -STOP "$paused"
pair_command b send 1 53 "$hex"
stream_wait_file "$work/a/stream/delivery"
cat "$work/payload" >&3
exec 3>&-
: >"$work/a/stream/shutdown"
: >"$work/b-received"
while [ "$(wc -c <"$work/b-received")" -lt 4096 ];do
 local_ready
 read -r seen kind incoming ppid size label protocol <"$local_path.meta"
 [ "$seen:$kind:$incoming:$ppid" = "$local_serial:MESSAGE:1:53" ]
 cat "$local_path.data" >>"$work/b-received"
 rm "$local_path.ready" "$local_path.meta" "$local_path.data"
 pair_command b consume "$local_serial"
 printf '%s\n' "$((local_serial+1))" >"$work/b/notice"
done
cmp "$work/payload" "$work/b-received"
if [ "$reset_expected" = 1 ];then
 local_ready
 pair_notice b CLOSE "$work/empty" 1
 [ -f "$work/a/stream/close-requested" ]
 [ ! -f "$work/a/stream/channel-closed" ]&&[ ! -f "$work/a/stream/shutdown-requested" ]
 [ ! -f "$work/a/channel.shutdown" ]
else pair_state a CLOSED;pair_state b CLOSED;fi
[ ! -f "$work/a/stream/shutdown-complete" ]
: >"$work/output-held-before-close"
kill -CONT "$paused";paused=
stream_wait_file "$work/a/stream/shutdown-complete"
pair_state a CLOSED;pair_state b CLOSED
for side in a b;do
 stream_metrics_snapshot "$work/$side/app.metrics"
 awk -v reset="$reset_expected" '$2==0&&$3==0&&$4==0&&$5==0&&$6==0&&$8==0&&$9==0&&$10==0&&$21==reset&&$22==reset&&$23==0&&$24==0&&$25==0&&(!reset||$1==0){ok=1}END{exit !ok}' "$work/metrics"
done
: >"$work/a/stream/stop";wait "$adapter";adapter=
wait "$sink";sink=
cmp "$work/payload" "$work/received"
[ -f "$work/a/stream/input-eof" ]
# Darwin sh may skip EXIT for a normally returning background function.
if [ -f "$work/a/stream-input.status" ];then [ "$(cat "$work/a/stream-input.status")" -eq 0 ];fi
awk '$1==0{ok=1}END{exit !ok}' "$work/a/stream.status"
[ ! -f "$work/a/stream/input-abandoned" ]
for side in a b;do : >"$work/$side/stop";done
wait "$left";left=;wait "$right";right=
for list in "$work/a/actors" "$work/b/actors" "$work/a/stream/actors";do
 while read -r actor;do
  if kill -0 "$actor" 2>/dev/null;then printf 'FAIL: live actor %s\n' "$actor" >&2;exit 1;fi
 done <"$list"
done
printf 'PASS: %s local reset%s before association shutdown, held output, duplex4096 bytes and retired actors (I-DATA%s)\n' "$peer_shell" "$reset_expected" "$expected"
