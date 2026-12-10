rtc_expect_reset() {
 case $RTC_EXPECT_RESET in 0|1) ;;*) return 1;;esac
 for reset_side in client answer;do
  reset_root=$contact;[ "$reset_side" != answer ]||reset_root=$answer
  rtc_record_snapshot "$reset_root/app.metrics" "$tracker/$reset_side-reset-metrics" 26 rtc_snapshot_pump||return 1
  awk -v n="$RTC_EXPECT_RESET" 'NF>=26&&$21==n{ok=1}END{exit !ok}' "$tracker/$reset_side-reset-metrics"||return 1
 done
 printf 'PASS: phase %s negotiated stream reset %s on both peers\n' "$rtc_phase" "$RTC_EXPECT_RESET"
}
