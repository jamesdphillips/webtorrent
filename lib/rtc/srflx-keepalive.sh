# Mapping maintenance is separate from peer consent and never renews its deadline.
srflx_keepalive() {
    [ -f "$base/gather-bound" ] || return 0
    gather_now=$(transport_now "$udp_binary") || return 1
    [ "$gather_now" -ge "${gather_keepalive_due-0}" ] || return 0
    gather_keepalive_due=$((gather_now+15000))
    gather_nonce=$(openssl rand -hex 12) || return 1
    ice_check_awk -v mode=indication -v nonce="$gather_nonce" -f "$ICE_ROOT/srflx-wire.awk" \
        /dev/null >"$base/gather-indication" || return 1
    udp_send "$base/gather-to" "$base/gather-indication"
}
