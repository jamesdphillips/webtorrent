peer_hash_packet() {
    packet_bytes=48
    if [ "$#" -eq 3 ];then packet_bytes=$((48+$(wc -c < "$3")));fi
    peer_send "$1" "$packet_bytes" || return 1
    dd if="$2" bs=1 skip=1 count=48 >&3 2>/dev/null || return 1
    [ "$#" -ne 3 ] || cat "$3" >&3
}
