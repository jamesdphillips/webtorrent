# Releasing an accept adapter before any channel exists needs no stream reset.
exec 3>&-
: >"$work/a/stream/shutdown"
stream_wait_file "$work/a/stream/shutdown-complete"
pair_state a CLOSED;pair_state b CLOSED
[ ! -f "$work/a/stream/open" ]&&[ ! -f "$work/a/stream/close-requested" ]
for side in a b;do
 stream_metrics_snapshot "$work/$side/app.metrics"
 awk '$1==0&&$2==0&&$4==0&&$6==0&&$8==0&&$22==0&&$23==0&&$24==0&&$25==0{ok=1}END{exit !ok}' "$work/metrics"
done
: >"$work/a/stream/stop";wait "$adapter";adapter=
wait "$sink";sink=
[ ! -s "$work/received" ]&&[ -f "$work/a/stream/input-eof" ]
if [ -f "$work/a/stream-input.status" ];then [ "$(cat "$work/a/stream-input.status")" -eq 0 ];fi
awk '$1==0{ok=1}END{exit !ok}' "$work/a/stream.status"
for side in a b;do : >"$work/$side/stop";done
wait "$left";left=;wait "$right";right=
for list in "$work/a/actors" "$work/b/actors" "$work/a/stream/actors";do
 while read -r actor;do if kill -0 "$actor" 2>/dev/null;then exit 1;fi;done <"$list"
done
printf 'PASS: %s early accept release before channel OPEN uses association shutdown without rejected reset (I-DATA%s)\n' "$peer_shell" "$expected"
