rtc_turn_fixture() {
    mkdir "$base/ws"
    for file in "$LIB_DIR/ws/"*.sh "$LIB_DIR/ws/"*.awk;do ln -s "$file" "$base/ws/${file##*/}";done
    rm "$base/ws/peer-offer.sh"
    sed 's/^peer_offer_due() {/peer_offer_due_all() {/' "$LIB_DIR/ws/peer-offer.sh" >"$base/ws/peer-offer.sh"
    printf '\npeer_offer_due(){ [ "$peer_slot" = 1 ]&&peer_offer_due_all; }\n' >>"$base/ws/peer-offer.sh"
    WS_ROOT=$base/ws;export WS_ROOT
    for file in "$project/test/turn-fixture-"*.sh;do ln -s "$file" "$base/runtime/${file##*/}";done
    mv "$base/runtime/browser-local.sh" "$base/runtime/rtc-direct-local.sh"
    cp "$project/test/rtc-turn-local.sh" "$base/runtime/browser-local.sh"
    RTC_TURN_ROOT=$base/turn;export RTC_TURN_ROOT
    mkdir "$RTC_TURN_ROOT"
    for phase in 1 2;do
        turn_server=$RTC_TURN_ROOT/server-$phase;turn_config=$RTC_TURN_ROOT/config-$phase
        mkdir "$turn_server" "$turn_config"
        ln -s "$base/clock" "$turn_server/udp"
        TURN_FIXTURE_MODE=transport TURN_DF_TEST=support "$peer_shell" "$ICE_ROOT/turn-fixture-server.sh" "$turn_server" >"$turn_server.log" 2>&1 &turn_pid=$!
        turn_jobs="$turn_jobs $turn_pid"
        wait_file "$turn_server/ready" "$turn_pid"
        od -An -v -tu1 "$turn_server/server-address" | awk -f "$ICE_ROOT/endpoint.awk" >"$turn_config/server"
        printf user >"$turn_config/username";printf pass >"$turn_config/password"
    done
}
rtc_turn_selected() {
    read -r selected_local selected_remote <"$contact/selected"
    [ "$selected_local" = "$(cat "$RTC_TURN_ROOT/server-$rtc_phase/relay/endpoint")" ]
    awk '/^a=candidate:/{n++;if($8!="relay")bad=1}END{exit !(n==1&&!bad)}' "$tracker/offer.sdp"
    printf 'PASS: selected relay in phase %s\n' "$rtc_phase"
}
