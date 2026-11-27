. "$project/test/rtc-magnet-mapping.sh"
. "$project/test/rtc-tcp-path.sh"
rtc_magnet_exchange() {
	tracker=$base/tracker/$rtc_phase;answer=$base/answerer-$rtc_phase
	mkdir "$answer"
	wait_file "$tracker/offer-ready" "$client"
	cp "$tracker/offer.sdp" "$answer/offer.sdp"
	awk -v host="${RTC_TCP_HOST-127.0.0.1}" '/^a=candidate:/{if($5!=host)exit 1;n++}END{if(!n)exit 1}' "$answer/offer.sdp"
	set -- BROWSER_SIGNAL_ROLE=answer
	[ -z "${RTC_PEER_INTERLEAVING-}" ] || set -- "$@" "CHANNEL_INTERLEAVING=$RTC_PEER_INTERLEAVING"
	[ -z "${RTC_PEER_SCTP_PORT-}" ] || set -- "$@" "CHANNEL_LOCAL_PORT=$RTC_PEER_SCTP_PORT"
	env "$@" "$peer_shell" "$LIB_DIR/rtc/peer-transport.sh" "$answer" "$$" \
	    >"$answer.log" 2>&1 9>&- &answerer=$!
	wait_file "$answer/answer-ready" "$answerer"
	awk -v host="${RTC_TCP_HOST-127.0.0.1}" '/^a=candidate:/{if($5!=host)exit 1;n++}END{if(!n)exit 1}' "$answer/answer.sdp"
	jq -nc --slurpfile offer "$tracker/selected.json" --rawfile sdp "$answer/answer.sdp" \
	    '{action:"announce",info_hash:$offer[0].info_hash,peer_id:"abcdefghijklmnopqrst",to_peer_id:$offer[0].peer_id,offer_id:$offer[0].offers[0].offer_id,answer:{type:"answer",sdp:$sdp}}' >"$tracker/answer.next"
	mv "$tracker/answer.next" "$tracker/answer.json"
	read -r selected_id <"$tracker/offer-id"
	contact=;limit=$(($(transport_now "$base/clock")+120000))
	while [ -z "$contact" ];do
	    [ "$(transport_now "$base/clock")" -lt "$limit" ];kill -0 "$client"
	    for candidate in "$base/cli-tmp"/webtorrent-info.*/$rtc_namespace/*/peers/*;do
	        [ -s "$candidate/offer-id" ] || continue
	        [ "$(cat "$candidate/offer-id")" != "$selected_id" ] || contact=$candidate
	    done
	    [ -n "$contact" ] || sleep .05
	done
	printf '%s\n' "$contact" >"$tracker/native-path"
	wait_file "$answer/transport.ready" "$answerer"
	wait_file "$contact/transport.ready" "$client"
	if [ -n "${RTC_EXPECT_RESET-}" ];then . "$project/test/rtc-reset-expect.sh";rtc_expect_reset||return 1;fi
	[ "${RTC_ICE_TCP-no}" != yes ]||rtc_tcp_path
	if [ "${RTC_ICE_MIXED-no}" = yes ];then . "$project/test/rtc-mixed-path.sh";rtc_mixed_path;fi
	if [ "${RTC_TCP_RESTART-no}" = yes ];then . "$project/test/rtc-tcp-restart.sh";rtc_tcp_restart;fi
	[ "${RTC_TURN-no}" != yes ] || rtc_turn_selected
	if [ -n "${RTC_EXPECT_LIMIT-}" ];then
	    cp "$contact/sctp" "$tracker/client-sctp"
	    cp "$answer/sctp" "$tracker/answer-sctp"
	    [ "$(cat "$tracker/client-sctp")" = "${RTC_PEER_SCTP_PORT-5000} $RTC_EXPECT_LIMIT" ]
	    [ "$(cat "$tracker/answer-sctp")" = "5000 $RTC_EXPECT_LIMIT" ]
	fi
	expected=$(jq -r '.peer_id|explode[]' "$tracker/selected.json" | awk '{printf "%02x",$1}')
	"$peer_shell" -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$@"' rtc-metadata-seed \
	    "$seed_root" stream "$expected" <"$answer/receive" >"$answer/send" 9>&- 2>"$tracker/seed.log" &seeder=$!
	wait_file "$contact/release" "$client"
	[ "${RTC_ICE_TCP-no}" != yes ]||rtc_tcp_metadata_snapshot
	if [ "${RTC_CLOSE_TRACE-no}" = yes ];then
	    "$peer_shell" "$project/test/rtc-close-snapshot.sh" "$contact" "$tracker" 9>&- &observer=$!
	fi
	: >"$tracker/drain-ping"
	wait_file "$tracker/server-complete" "$server"
	wait_file "$answer/owner.status" "$answerer"
	wait "$answerer";answerer=
	awk '{n+=$1}END{print n+0}' "$seed_root"/peers/*/uploaded >"$tracker/uploaded"
	stop_children "$seeder";seeder=
	[ "$(cat "$tracker/client-owner.status")" -eq 0 ] && [ "$(cat "$answer/owner.status")" -eq 0 ]||return 1
	[ -f "$tracker/client-shutdown-complete" ] && [ -f "$answer/stream/shutdown-complete" ]||return 1
	[ -f "$tracker/pong-before-stop" ] && [ -f "$tracker/stopped" ]||return 1
	[ -z "$observer" ] || { wait "$observer";observer=; }
	rtc_magnet_mapping
	if [ -n "${RTC_EXPECT_INTERLEAVING-}" ];then
	    awk -v expected="$RTC_EXPECT_INTERLEAVING" 'NF>=26&&$26==expected{ok=1}END{exit !ok}' "$answer/app.metrics"
	fi
}
