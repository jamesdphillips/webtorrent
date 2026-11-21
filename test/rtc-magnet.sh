set -eu
cd "$(dirname "$0")/.."
. ./test/rtc-magnet-fixture.sh
ICE_PEER_SHELL=$peer_shell TMPDIR=$base/cli-tmp/ "$peer_shell" bin/webtorrent info "$uri" \
    >"$base/cli.out" 2>"$base/cli.err" 9>&- &client=$!
wait_file "$base/tracker/offer-ready" "$client"
cp "$base/tracker/offer.sdp" "$base/answerer/offer.sdp"
awk '/^a=candidate:/{if($5!="127.0.0.1")exit 1;n++}END{if(!n)exit 1}' "$base/answerer/offer.sdp"
BROWSER_SIGNAL_ROLE=answer "$peer_shell" "$LIB_DIR/rtc/peer-transport.sh" "$base/answerer" "$$" \
    >"$base/answerer.log" 2>&1 9>&- &answerer=$!
wait_file "$base/answerer/answer-ready" "$answerer"
awk '/^a=candidate:/{if($5!="127.0.0.1")exit 1;n++}END{if(!n)exit 1}' "$base/answerer/answer.sdp"
jq -nc --slurpfile offer "$base/tracker/selected.json" --rawfile sdp "$base/answerer/answer.sdp" \
    '{action:"announce",info_hash:$offer[0].info_hash,peer_id:"abcdefghijklmnopqrst",to_peer_id:$offer[0].peer_id,offer_id:$offer[0].offers[0].offer_id,answer:{type:"answer",sdp:$sdp}}' >"$base/tracker/answer.next"
mv "$base/tracker/answer.next" "$base/tracker/answer.json"
read -r selected_id <"$base/tracker/offer-id"
contact=;limit=$(($(transport_now "$base/clock")+120000))
while [ -z "$contact" ];do
    [ "$(transport_now "$base/clock")" -lt "$limit" ];kill -0 "$client"
    for candidate in "$base/cli-tmp"/webtorrent-info.*/rtc-metadata/*/peers/*;do
        [ -s "$candidate/offer-id" ] || continue
        [ "$(cat "$candidate/offer-id")" != "$selected_id" ] || contact=$candidate
    done
    [ -n "$contact" ] || sleep .05
done
printf '%s\n' "$contact" >"$base/tracker/native-path"
wait_file "$base/answerer/transport.ready" "$answerer"
wait_file "$contact/transport.ready" "$client"
expected=$(jq -r '.peer_id|explode[]' "$base/tracker/selected.json" | awk '{printf "%02x",$1}')
"$peer_shell" -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$@"' rtc-metadata-seed \
    "$seed_root" stream "$expected" <"$base/answerer/receive" >"$base/answerer/send" 9>&- 2>"$base/seed.log" &seeder=$!
wait_file "$contact/release" "$client"
: >"$base/tracker/drain-ping"
wait_file "$base/tracker/server-complete" "$handler"
wait "$client";client=
wait "$handler";handler=
wait_file "$base/answerer/owner.status" "$answerer"
wait "$answerer";answerer=
stop_children "$seeder";seeder=
jq -e --arg hash "$hash" '.InfoHash==$hash and .Name=="tiny"' "$base/cli.out" >/dev/null
[ "$(cat "$base/tracker/client-owner.status")" -eq 0 ] && [ "$(cat "$base/answerer/owner.status")" -eq 0 ]
[ -f "$base/tracker/client-shutdown-complete" ] && [ -f "$base/answerer/stream/shutdown-complete" ]
[ -f "$base/tracker/pong-before-stop" ] && [ -f "$base/tracker/stopped" ]
printf 'PASS: CLI magnet metadata via local WS/ICE/DTLS/SCTP, two binary blocks, verified hash and graceful owners\n'
