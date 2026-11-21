turn_exchange() {
    turn_response_verified=no;turn_status=
    turn_transaction=$(openssl rand -hex 12) || return 1
    cat "$turn_attributes" >"$turn_dir/manifest" || return 1
    if [ -n "$turn_target" ];then turn_xor_attribute "$turn_target" "$turn_transaction" 18 >>"$turn_dir/manifest" || return 1;fi
    integrity=no
    if [ -n "$turn_keyhex" ];then cat "$turn_dir/credentials" >>"$turn_dir/manifest" || return 1;integrity=$turn_integrity_mode;fi
    turn_awk -v method="$turn_method" -v class=0 -v transaction="$turn_transaction" -v integrity="$integrity" \
        -f "$ICE_ROOT/turn-wire.awk" "$turn_dir/manifest" >"$turn_dir/unsigned" || return 1
    if [ -n "$turn_keyhex" ];then
        turn_crypto seal "$turn_keyhex" "$turn_mac" <"$turn_dir/unsigned" >"$turn_dir/request" || return 1
    else cp "$turn_dir/unsigned" "$turn_dir/request" || return 1;fi
    count=0;due=$(transport_now "$udp_binary");delay=500
    while :;do
        [ ! -f "$turn_dir/stop" ] || return 1
        now=$(transport_now "$udp_binary") || return 1
        [ -z "${turn_rpc_deadline-}" ] || [ "$now" -lt "$turn_rpc_deadline" ] || return 1
        if [ "$now" -ge "$due" ];then
            [ "${turn_transport-udp}" = udp ] || [ "$count" -eq 0 ] || return 1
            [ "$count" -lt 7 ] || return 1
            [ "$count" -ne 0 ] || turn_sent_at=$now
            turn_packet_send "$turn_dir/server" "$turn_dir/request" || return 1
            count=$((count+1));due=$((now+delay));delay=$((delay*2))
            [ "$count" -ne 7 ] || due=$((now+8000))
            [ "${turn_transport-udp}" = udp ] || due=$((now+39500))
        fi
        turn_pump || return 1
        status=0;turn_packet_read 100 || status=$?
        case $status in 2) continue;;0) ;;*) return 1;;esac
        udp_same_peer "$udp_dir/from" "$turn_dir/server" || continue
        if ! turn_fields "$udp_dir/body" "$turn_method" "$turn_transaction" >"$turn_dir/fields";then
            turn_store_data || return 1;continue
        fi
        turn_load_fields "$turn_dir/fields"
        case $turn_class in 2|3) ;;*) continue;;esac
        if [ -z "$turn_keyhex" ];then
            case $turn_status in 401|300) ;;*) continue;;esac
        elif [ "$turn_integrity" != no ];then
            [ "$turn_integrity" = "$turn_mac" ] || continue
            turn_crypto auth "$turn_keyhex" "$turn_mac" <"$udp_dir/body" >"$turn_dir/authenticated" || continue
        else [ "$turn_status" = 438 ] || continue;fi
        turn_response_verified=yes;return 0
    done
}
turn_call() {
    turn_method=$1;turn_attributes=$2;turn_target=${3-};round=0
    while [ "$round" -lt 4 ];do
        round=$((round+1));turn_exchange || return 1
        case $turn_status in
            0) return 0;;
            401) [ -z "$turn_keyhex" ] || return 1;turn_apply_challenge || return 1;;
            438) [ -n "$turn_keyhex" ] || return 1;turn_apply_challenge || return 1;;
            437) rm -f "$turn_dir/allocated";return 1;;
            *) return 1;;
        esac
    done
    return 1
}
