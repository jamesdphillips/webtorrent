update_rejections() {
 for rejection in 95 96 97 98 99;do
  if [ "$rejection" = 98 ];then cp "$offerer/restart.out.sdp" "$receiver/restart.in.sdp"
  else
   awk -v mode="$rejection" '{
    if(/^o=/)$3=$3+1
    if(/^a=ice-ufrag:/&&mode==99)$0="a=ice-ufrag:abcdabcd"
    if(/^a=ice-options:/&&mode==97)$0=$0" trickle"
    if(/^m=/){if(mode==95)print "a=ice-lite";if(mode==96)print "a=ice-pacing:20"}
    print
   }' "$offerer/restart.out.sdp" >"$receiver/restart.in.sdp"
  fi
  update_signal "$receiver" "$rejection" remote-offer
  update_wait "$receiver" restart.rejected "$rejection"
  [ "$(cat "$receiver/restart.rejected")" = "$rejection invalid-offer" ]||return 1
  update_stable||return 1
  for update_side in "$contact" "$answer";do [ "$(cat "$update_side/sctp")" = '5000 128' ]||return 1;done
 done
 printf 'PASS: stale origins, partial credentials and changed ICE options, pacing or lite mode rejected without changing live state\n'
}
