fixture_packet() {
    turn_awk -v method="$request_method" -v class="$1" -v transaction="$request_transaction" -v integrity="$2" \
        -f "$ICE_ROOT/turn-wire.awk" "$root/response-attributes" >"$root/unsigned" || return 1
    if [ "$2" = sha256 ];then
        turn_crypto seal "$fixture_key" sha256 <"$root/unsigned" >"$root/response" || return 1
    else cp "$root/unsigned" "$root/response" || return 1;fi
}
fixture_response() {
    fixture_packet "$@" || return 1
    udp_send "$root/client-to" "$root/response"
}
fixture_challenge() {
    printf '9 %s\n20 %s\n21 %s\n32770 0001000000020000\n' "$1" "$fixture_realm" "$fixture_nonce" >"$root/response-attributes"
    fixture_response 3 "$2"
}
fixture_relay_in() {
    packet=$root/relay/in/$relay_in
    [ -f "$packet" ] || return 0
    mv "$packet" "$root/relay-packet" || return 1
    relay_in=$(((relay_in+1)%32))
    dd if="$root/relay-packet" bs=28 count=1 2>/dev/null >"$root/relay-from" || return 1
    reply_peer=$(od -An -v -tu1 "$root/relay-from" | awk -f "$ICE_ROOT/endpoint.awk") || return 1
    dd if="$root/relay-packet" bs=1 skip=28 2>/dev/null >"$root/relay-data" || return 1
    response_transaction=$(openssl rand -hex 12) || return 1
    turn_xor_attribute "$reply_peer" "$response_transaction" 18 >"$root/data-attributes" || return 1
    printf '19 %s\n' "$(turn_hex "$root/relay-data")" >>"$root/data-attributes" || return 1
    turn_awk -v method=7 -v class=1 -v transaction="$response_transaction" -v integrity=no \
        -f "$ICE_ROOT/turn-wire.awk" "$root/data-attributes" >"$root/data-indication" || return 1
    udp_send "$root/client-to" "$root/data-indication" || return 1
    wc -c <"$root/relay-data" >>"$root/relayed"
}
