. "$(dirname "$0")/turn-tcp-fixture.sh"
worker=
turn_tcp_extra_clean(){ stop_children "$worker"; }
ICE_REQUIRE_CONSENT=yes BASE_CONTROL_PRIORITY=yes "$peer_shell" "$ICE_ROOT/turn-base-worker.sh" \
    "$work/base" "$control_host" 65535 test "$$" "$udp_binary" "$work/config" >"$work/worker.log" 2>&1 9>&- &worker=$!
tcp_client_address
wait_file "$work/peer/peer-ready" "$peer"
. "$ICE_ROOT/turn-base-transfer.sh"
