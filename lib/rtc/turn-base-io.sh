turn_base_parse() {
    [ -f "$base/out/$turn_out_index" ] || return 2
    cp "$base/out/$turn_out_index" "$base/sending" || return 1
    size=$(wc -c <"$base/sending") || return 1
    [ "$size" -ge 28 ] && [ "$size" -le 65563 ] || return 1
    dd if="$base/sending" bs=28 count=1 2>/dev/null >"$base/target" || return 1
    pending_peer=$(od -An -v -tu1 "$base/target" | awk -f "$ICE_ROOT/endpoint.awk") || return 1
}
turn_base_advance() {
    rm "$base/out/$turn_out_index" || return 1
    turn_out_index=$(((turn_out_index+1)%32))
}
turn_base_out() {
    code=0;turn_base_parse || code=$?
    case $code in 2) return 0;;0) ;;*) return 1;;esac
    if ! base_permitted;then turn_base_advance;return;fi
    turn_permitted "$pending_peer" || return 0
    dd if="$base/sending" bs=1 skip=28 2>/dev/null >"$base/output-body" || return 1
    turn_send "$pending_peer" "$base/output-body" || return 1
    turn_base_advance
}
turn_base_in() {
    for drain in 1 2 3 4;do
        [ -f "$turn_dir/data/$turn_data_in/ready" ] || break
        turn_receive "$base/input-body" "$base/input-peer" 0 || return 1
        read -r input_peer <"$base/input-peer" || return 1
        ice_route "$input_peer" "$base/input-from" || return 1
        cat "$base/input-from" "$base/input-body" >"$udp_dir/packet" || return 1
        first=$(od -An -N1 -tu1 "$base/input-body") || return 1;first=${first:-0}
        udp_received=$(transport_now "$udp_binary") || return 1
        base_input_queue || return 1
    done
}
turn_pump() {
    if [ -f "$base/stop" ];then
        [ -n "${turn_rpc_deadline-}" ] || turn_rpc_deadline=$(($(transport_now "$udp_binary")+2000))
        return 0
    fi
    turn_base_in && turn_base_out
}
turn_base_permission() {
    code=0;turn_base_parse || code=$?
    case $code in 2) return 0;;0) ;;*) return 1;;esac
    base_permitted || return 0
    turn_permission_path "$pending_peer" || return 1
    permission_until=0
    if [ -f "$turn_permission_file" ];then read -r permission_until <"$turn_permission_file" || return 1;fi
    if [ "$permission_until" -lt "$(($(transport_now "$udp_binary")+120000))" ];then
        turn_permission "$pending_peer" || return 1
    fi
}
