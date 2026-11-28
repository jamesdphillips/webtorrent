seed_output=$answer/send
if [ "${RTC_IDENTITY_DOWNLOAD-no}:$rtc_phase" = yes:2 ];then
 seed_output=$tracker/seed-output;mkfifo "$seed_output"
fi
"$peer_shell" -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$@"' rtc-metadata-seed \
 "$seed_root" stream "$expected" <"$answer/receive" >"$seed_output" 9>&- 2>"$tracker/seed.log" &seeder=$!
if [ "${RTC_IDENTITY_DOWNLOAD-no}:$rtc_phase" = yes:2 ];then
 "$peer_shell" "$project/test/rtc-identity-cli/relay.sh" "$tracker" "$$" "$base/clock" \
  <"$seed_output" >"$answer/send" 9>&- 2>"$tracker/relay.log" &identity_relay=$!
 . "$project/test/rtc-identity-cli/exchange.sh"
fi
