rtc_downloads_closed() {
 for index in 1 2;do
  [ "$index" -le "$RTC_SEED_CLIENTS" ]||break
  [ -f "$hub/download$index/closed" ]||return 1
 done
}
rtc_seed_answer() {
 for index in 1 2;do
  [ "$index" -le "$RTC_SEED_CLIENTS" ]||break
  destination=$hub/download$index
  [ -f "$destination/offer.json" ]||continue
  if jq -e --slurpfile offer "$destination/offer.json" --slurpfile seed "$root/started.json" \
   '.offer_id==$offer[0].offer_id and .to_peer_id==$offer[0].peer_id and .info_hash==$offer[0].info_hash and .peer_id==$seed[0].peer_id' "$root/message.json" >/dev/null;then
   jq -c '{action:"announce",answer:.answer,offer_id:.offer_id,peer_id:.peer_id,info_hash:.info_hash}' "$root/message.json" >"$destination/answer.next"
   mv "$destination/answer.next" "$destination/answer.json";return
  fi
 done
 return 1
}
