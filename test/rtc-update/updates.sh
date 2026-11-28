for generation in 1 2;do
 offerer=$contact;receiver=$answer;new_limit=128
 if [ "$generation" = 2 ];then offerer=$answer;receiver=$contact;new_limit=1024;fi
 update_signal "$offerer" "$generation" update
 update_wait "$offerer" restart.out.ready "$generation"
 [ "$(cat "$offerer/restart.out.meta")" = "$generation offer" ]
 [ "$(grep -c '^a=candidate:' "$offerer/restart.out.sdp")" = 1 ]
 if [ "$RTC_TRAFFIC_CARRIER" = tcp ];then grep -q '^a=connection:existing$' "$offerer/restart.out.sdp"
 else grep -q '^m=.* UDP/DTLS/SCTP ' "$offerer/restart.out.sdp";fi
 traffic_sdp_forward "$offerer/restart.out.sdp" "$receiver/restart.in.sdp"
 awk -v n="$new_limit" '{if(/^a=max-message-size:/)$0="a=max-message-size:"n;print}' "$receiver/restart.in.sdp" >"$receiver/restart.in.next"
 mv "$receiver/restart.in.next" "$receiver/restart.in.sdp"
 mkdir "$base/parse$generation"
 awk -v dir="$base/parse$generation" -f "$LIB_DIR/rtc/browser-offer.awk" "$receiver/restart.in.sdp" >"$base/parse$generation/plan"
 if [ "$generation" = 1 ];then grep -q '^a=remote-candidates:1 ' "$offerer/restart.out.sdp"
 else ! grep -q '^a=remote-candidates:' "$offerer/restart.out.sdp";fi
 update_signal "$receiver" "$generation" remote-offer
 update_wait "$receiver" restart.out.ready "$generation"
 [ "$(cat "$receiver/restart.out.meta")" = "$generation answer" ]
 [ "$(grep -c '^a=candidate:' "$receiver/restart.out.sdp")" = 1 ]
 if [ "$RTC_TRAFFIC_CARRIER" = tcp ];then grep -q '^a=connection:existing$' "$receiver/restart.out.sdp"
 else grep -q '^m=.* UDP/DTLS/SCTP ' "$receiver/restart.out.sdp";fi
 if [ "$generation" = 1 ];then
  awk '{if(/^a=ice-ufrag:/)$0="a=ice-ufrag:abcdabcd";if(/^a=ice-pwd:/)$0="a=ice-pwd:abcdefghijklmnopqrstuvwx";print}' "$receiver/restart.out.sdp" >"$offerer/restart.in.sdp"
  update_signal "$offerer" "$generation" remote-answer
  update_wait "$offerer" restart.rejected "$generation"
  [ "$(cat "$offerer/restart.rejected")" = "$generation invalid-answer" ]
  update_stable
 fi
 awk -v n="$new_limit" '{if(/^a=max-message-size:/)$0="a=max-message-size:"n;print}' "$receiver/restart.out.sdp" >"$offerer/restart.in.sdp"
 update_signal "$offerer" "$generation" remote-answer
 update_wait "$receiver" restart.done "$generation"
 update_wait "$offerer" restart.done "$generation"
 update_stable
 RTC_TRAFFIC_NEW_LIMIT=$new_limit
 traffic_roundtrip 3
 traffic_peer_limits
 [ "$generation" != 1 ]||update_rejections
 printf 'PASS: same-credential SDP update %s cap%s retains both socket owners, ICE paths and DTLS/SCTP identity\n' "$generation" "$new_limit"
done
traffic_post a shutdown
traffic_closed "$contact";traffic_closed "$answer"
: >"$contact/stop";: >"$answer/stop"
wait "$left";left=;wait "$right";right=
printf 'PASS: ordinary SDP updates, exact duplex bytes and graceful shutdown\n'
