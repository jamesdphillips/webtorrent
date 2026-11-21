. "$ICE_ROOT/turn-stream.sh"
turn_socket_open() {
    turn_transport=udp;turn_stream_reader=
    if [ -f "$config/transport" ];then turn_transport=$(cat "$config/transport") || return 1;fi
    case $turn_transport in udp|tcp|tls) ;;*) return 1;;esac
    "$udp_binary" resolve "$host" 0 >"$base/bind" || return 1
    local_endpoint=$(od -An -v -tu1 "$base/bind" | awk -f "$ICE_ROOT/endpoint.awk") || return 1
    turn_awk -v base_endpoint="$local_endpoint" -f "$ICE_ROOT/srflx-server.awk" "$config/server" >"$base/server-plan" || return 1
    read -r server_endpoint server_host server_port <"$base/server-plan" || return 1
    "$udp_binary" resolve "$server_host" "$server_port" >"$base/server-address" || return 1
    if [ "$turn_transport" = udp ];then
        udp_open "$base/socket" 0 "$base/bind" || return 1
        local_endpoint=$(od -An -v -tu1 "$udp_dir/local" | awk -f "$ICE_ROOT/endpoint.awk")
    else
        . "$ICE_ROOT/turn-stream.sh"
        turn_peer_name=-
        if [ "$turn_transport" = tls ];then turn_peer_name=$(cat "$config/server-name") || return 1;fi
        turn_stream_open "$base/socket" "$base/server-address" "$server_host" "$server_port" "$turn_transport" "$turn_peer_name"
    fi
}
turn_socket_close() {
    case ${turn_transport-udp} in udp) udp_close;;tcp|tls) turn_stream_close;;esac
}
