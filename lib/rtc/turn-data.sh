turn_alive() {
    [ -f "$turn_dir/allocated" ] && [ "$(transport_now "$udp_binary")" -lt "$turn_expires" ]
}
turn_permission_path() {
    key=$(turn_awk -v endpoint="$1" -f /dev/stdin <<'AWK'
BEGIN{if(!ice_endpoint_valid(endpoint))exit 1;split(endpoint,e,":");print e[1] "-" e[2]}
AWK
    ) || return 1
    turn_permission_file=$turn_dir/permissions/$key
}
turn_permitted() {
    turn_alive && turn_permission_path "$1" || return 1
    [ -s "$turn_permission_file" ] || return 1
    read -r permission_until <"$turn_permission_file" || return 1
    [ "$(transport_now "$udp_binary")" -lt "$permission_until" ]
}
turn_permission() {
    turn_alive && turn_permission_path "$1" || return 1
    permission_file=$turn_permission_file;permission_now=$(transport_now "$udp_binary") || return 1
    permission_count=0
    for permission_entry in "$turn_dir/permissions/"*;do
        [ -f "$permission_entry" ] || continue
        read -r permission_until <"$permission_entry" || return 1
        if [ "$permission_until" -le "$permission_now" ];then rm "$permission_entry" || return 1
        else permission_count=$((permission_count+1));fi
    done
    [ -f "$permission_file" ] || [ "$permission_count" -lt 256 ] || return 1
    : >"$turn_dir/operation"
    turn_call 8 "$turn_dir/operation" "$1" || return 1
    permission_until=$((turn_sent_at+300000))
    [ "$(transport_now "$udp_binary")" -lt "$permission_until" ] || return 1
    printf '%s\n' "$permission_until" >"$permission_file"
}
turn_send() {
    case $#:${3-0} in 2:0|3:0) turn_to=$turn_dir/server;;3:1) turn_to=$turn_dir/df;[ -f "$turn_to" ]||return 1;;*) return 1;;esac
    turn_permitted "$1" || return 1
    send_transaction=$(openssl rand -hex 12) || return 1
    turn_xor_attribute "$1" "$send_transaction" 18 >"$turn_dir/indication-attributes" || return 1
    [ "$(wc -c <"$2")" -le 65460 ] || return 1
    printf '19 %s\n' "$(turn_hex "$2")" >>"$turn_dir/indication-attributes" || return 1
    [ "${3-0}" = 0 ]||printf '26\n' >>"$turn_dir/indication-attributes"||return 1
    turn_awk -v method=6 -v class=1 -v transaction="$send_transaction" -v integrity=no \
        -f "$ICE_ROOT/turn-wire.awk" "$turn_dir/indication-attributes" >"$turn_dir/indication" || return 1
    [ "$(wc -c <"$turn_dir/indication")" -le 65507 ] || return 1
    turn_packet_send "$turn_to" "$turn_dir/indication"
}
turn_store_data() {
    [ -f "$turn_dir/allocated" ] || return 0
    turn_fields "$udp_dir/body" 7 >"$turn_dir/data-fields" || return 0
    turn_load_fields "$turn_dir/data-fields"
    [ "$turn_class" = 1 ] && [ "$turn_have_data" = yes ] && [ -n "$turn_peer" ] || return 0
    turn_permitted "$turn_peer" || return 0
    data_slot=$turn_dir/data/$turn_data_out
    [ ! -d "$data_slot" ] || return 0
    mkdir "$data_slot" || return 1
    printf '%s\n' "$turn_peer" >"$data_slot/peer" || return 1
    printf '%s\n' "$turn_data" | turn_unhex >"$data_slot/body" || return 1
    : >"$data_slot/ready";turn_data_out=$(((turn_data_out+1)%32))
}
turn_receive() {
    [ "$#" -eq 3 ] || return 1
    case $3 in ''|*[!0-9]*) return 1;;esac
    [ "$3" -le 2147483647 ] || return 1
    receive_deadline=$(($(transport_now "$udp_binary")+$3))
    while turn_alive;do
        data_slot=$turn_dir/data/$turn_data_in
        if [ -f "$data_slot/ready" ];then
            cp "$data_slot/body" "$1" && cp "$data_slot/peer" "$2" && rm -rf "$data_slot" || return 1
            turn_data_in=$(((turn_data_in+1)%32));return 0
        fi
        [ "$(transport_now "$udp_binary")" -lt "$receive_deadline" ] || return 2
        status=0;turn_packet_read 100 || status=$?
        case $status in 2) continue;;0) ;;*) return 1;;esac
        udp_same_peer "$udp_dir/from" "$turn_dir/server" || continue
        turn_store_data || return 1
    done
    return 1
}
