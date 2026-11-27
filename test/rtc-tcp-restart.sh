rtc_restart_forward() {
 if [ -n "${RTC_RESTART_MESSAGE_LIMIT-}" ];then
  awk -v n="$RTC_RESTART_MESSAGE_LIMIT" '{if($0~/^a=max-message-size:/)$0="a=max-message-size:"n;print}' "$1" >"$2"
 else cp "$1" "$2";fi
}
. "$project/test/rtc-tcp-restart-state.sh"
rtc_restart_signal() {
 printf '1 %s\n' "$2" >"$1/restart.next"&&mv "$1/restart.next" "$1/restart.request"
}
rtc_restart_sdp() {
 for restart_attr in ice-ufrag ice-pwd;do
  old_value=$(sed -n "s/^a=$restart_attr://p" "$1")
  new_value=$(sed -n "s/^a=$restart_attr://p" "$2")
  [ -n "$new_value" ]&&[ "$old_value" != "$new_value" ]||return 1
 done
 for restart_attr in fingerprint sctp-port;do
  [ "$(sed -n "s/^a=$restart_attr://p" "$1")" = "$(sed -n "s/^a=$restart_attr://p" "$2")" ]||return 1
 done
 grep -q '^a=connection:new' "$2"&&grep -q '^m=.*TCP/DTLS/SCTP' "$2"
}
rtc_tcp_restart() {
 [ "$rtc_phase" = 2 ]||return 0
 if [ -n "${RTC_RESTART_MESSAGE_LIMIT-}" ];then
  [ "$(cat "$contact/sctp")" = '5000 65536' ]&&[ "$(cat "$answer/sctp")" = '5000 65536' ]||return 1
 fi
 restart_root=$contact;rtc_restart_snapshot client||return 1
 restart_root=$answer;rtc_restart_snapshot answer||return 1
 rtc_restart_signal "$contact" offer||return 1
 wait_file "$contact/restart.out.ready" "$client"||return 1
 [ "$(cat "$contact/restart.out.meta")" = '1 offer' ]||return 1
 rtc_restart_sdp "$contact/offer.sdp" "$contact/restart.out.sdp"||return 1
 restart_root=$contact;rtc_restart_retained client&&rtc_restart_association client||return 1
 rtc_restart_forward "$contact/restart.out.sdp" "$answer/restart.in.sdp"&&rtc_restart_signal "$answer" remote-offer||return 1
 wait_file "$answer/restart.out.ready" "$answerer"||return 1
 [ "$(cat "$answer/restart.out.meta")" = '1 answer' ]||return 1
 rtc_restart_sdp "$answer/answer.sdp" "$answer/restart.out.sdp"||return 1
 sleep 1
 restart_root=$answer;rtc_restart_retained answer&&rtc_restart_association answer||return 1
 restart_root=$contact;rtc_restart_retained client&&rtc_restart_association client||return 1
 rtc_restart_forward "$answer/restart.out.sdp" "$contact/restart.in.sdp"&&rtc_restart_signal "$contact" remote-answer||return 1
 restart_root=$contact;rtc_restart_wait&&rtc_restart_association client||return 1
 restart_root=$answer;rtc_restart_wait&&rtc_restart_association answer||return 1
 for restart_side in client answer;do
  restart_root=$contact;[ "$restart_side" != answer ]||restart_root=$answer
  read -r restart_new <"$restart_root/dtls-connection"||return 1
  [ "$restart_new" != "$(cat "$tracker/restart-$restart_side/socket")" ]||return 1
  rtc_restart_retired "$restart_side"||return 1
 done
 if [ "${RTC_ICE_MIXED-no}" = yes ];then rtc_tcp_selected||return 1
 else rtc_tcp_path||return 1;fi
 if [ -n "${RTC_RESTART_MESSAGE_LIMIT-}" ];then
  [ "$(cat "$contact/sctp")" = "5000 $RTC_RESTART_MESSAGE_LIMIT" ]&&[ "$(cat "$answer/sctp")" = "5000 $RTC_RESTART_MESSAGE_LIMIT" ]||return 1
  printf 'PASS: both live streams honor changed SDP message limit %s\n' "$RTC_RESTART_MESSAGE_LIMIT"
 fi
 printf 'PASS: browser ICE restart retains old carriers during signaling, replaces the selected paths, preserves live DTLS/SCTP identity and retires old owners\n'
}
