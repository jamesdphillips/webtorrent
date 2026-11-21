turn_follow() {
    [ "${turn_response_verified-no}" = yes ] && [ "$turn_method:${turn_class-}:$turn_status" = 3:3:300 ] && [ ! -f "$turn_dir/allocated" ] || return 1
    redirect_source=$(od -An -v -tu1 "$turn_dir/server" | awk -f "$ICE_ROOT/endpoint.awk") || return 1
    redirect_now=$(transport_now "$udp_binary") || return 1
    turn_awk -v source="$redirect_source" -v target="$turn_alternate" -v hops="${turn_redirect_hops-0}" \
        -v now="$redirect_now" -f "$ICE_ROOT/turn-follow.awk" \
        "$turn_dir/redirect-history" >"$turn_dir/redirect-next" || return 1
    redirect_name=${turn_certificate_name-}
    if [ "${turn_transport-udp}" = tls ];then
        [ -z "$turn_alt_domain" ] || redirect_name=$turn_alt_domain
        [ -n "$redirect_name" ] || return 1
    fi
    printf '%s\n' "$turn_alternate" | turn_awk -v base_endpoint="$redirect_source" \
        -f "$ICE_ROOT/srflx-server.awk" >"$turn_dir/redirect-plan" || return 1
    read -r redirect_endpoint redirect_ip redirect_port <"$turn_dir/redirect-plan" || return 1
    "$udp_binary" resolve "$redirect_ip" "$redirect_port" >"$turn_dir/server.next" || return 1
    turn_redirect_hops=$((${turn_redirect_hops-0}+1))
    if [ "${turn_transport-udp}" != udp ];then turn_reconnect || return 1;fi
    mv "$turn_dir/server.next" "$turn_dir/server" && mv "$turn_dir/redirect-next" "$turn_dir/redirect-history" || return 1
    server_endpoint=$redirect_endpoint;turn_certificate_name=$redirect_name
    turn_keyhex= turn_nonce= turn_realm= turn_selection= turn_anonymous=0
}
turn_reconnect() {
    previous_guard=${turn_guard_pid-};stop_children "$previous_guard";turn_guard_pid=
    [ -z "$previous_guard" ] || native_guard=
    turn_stream_close
    turn_connection_serial=$((${turn_connection_serial-0}+1))
    turn_stream_open "$turn_dir/connection$turn_connection_serial" "$turn_dir/server.next" \
        "$redirect_ip" "$redirect_port" "$turn_transport" "$redirect_name" || return 1
    if [ -n "$previous_guard" ];then
        (exec 7>&-;base_native_guard "$$") &native_guard=$!
        turn_guard_pid=$native_guard
        printf '%s\n' "$udp_pid" "${guard-}" "$native_guard" >"$base/actors"
    fi
}
