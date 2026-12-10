rebind_pressure_fill() {
 printf '\177' >"$work/pressure-payload"
 pressure_count=0
 while [ "$pressure_count" -lt 64 ];do
  pair_command a send 0 53 7f||return 1
  pressure_count=$((pressure_count+1))
 done
 until awk '$4==64&&$5==64&&$6==0{ok=1}END{exit !ok}' "$work/b/app.metrics"&&awk '$2==0&&$8==0{ok=1}END{exit !ok}' "$work/a/app.metrics";do pair_pump;done
}
rebind_pressure_close() {
 pair_reject b retire||return 1
 pair_record_snapshot "$work/b/app.metrics" "$work/metrics" 26||return 1
 awk '$1==1&&$4==64{ok=1}END{exit !ok}' "$work/metrics"||return 1
 pair_notice b MESSAGE "$work/pressure-payload"||return 1
 pair_command b retire||return 1
 pressure_count=0
 while [ "$pressure_count" -lt 63 ];do
  pair_notice b MESSAGE "$work/pressure-payload"||return 1
  pressure_count=$((pressure_count+1))
 done
 printf 'PASS: full old inbox retains all64 messages, retries retirement and emits exactly one final close notice\n'
}
