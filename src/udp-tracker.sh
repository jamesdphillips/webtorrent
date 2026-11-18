udp_codec() {
    od -An -v -tu1 "$1" > "$udp_dir/bytes" || return 1
    shift
    awk -f "$SRC_DIR/../lib/bytes.awk" -f "$SRC_DIR/udp-tracker.awk" "$@" "$udp_dir/bytes"
}
udp_exchange() {
    udp_now=$(transport_now "$udp_binary") || return 1
    [ "$udp_now" -lt "$udp_end" ] || return 2
    udp_delay=$(udp_codec /dev/null -v mode=delay -v attempt="$attempt") || return 1
    udp_until=$((udp_now+udp_delay))
    [ "$udp_until" -le "$udp_end" ] || udp_until=$udp_end
    udp_send "$udp_dir/to" "$udp_dir/request" || return 1
    while :; do
        udp_now=$(transport_now "$udp_binary") || return 1
        [ "$udp_now" -lt "$udp_until" ] || return 2
        udp_timeout "$((udp_until-udp_now))" || return 1
        status=0; udp_receive || status=$?
        [ "$status" -eq 0 ] || return "$status"
        udp_same_peer "$udp_dir/from" "$udp_dir/to" || continue
        status=0
        udp_codec "$udp_dir/body" -v mode=response -v transaction="$transaction" -v expected="$action" \
            -v family="$family" -v cookie_file="$udp_dir/cookie" -v interval_file="$udp_dir/interval" \
            > "$udp_dir/peers" || status=$?
        [ "$status" -ne 2 ] || continue
        return "$status"
    done
}
udp_tracker() {
    udp_task "$@" & udp_request=$!
    udp_status=0
    wait "$udp_request" || udp_status=$?
    udp_request=
    return "$udp_status"
}
udp_task() (
    udp_pid= udp_reader= directory=
    . "$SRC_DIR/../lib/datagram.sh"
    . "$SRC_DIR/../lib/clock.sh"
    trap 'udp_close; [ -z "$directory" ] || rm -rf "$directory"' 0
    trap 'exit 1' INT HUP TERM
    udp_binary=$work/datagram
    directory=$(mktemp -d "$work/udp-tracker.XXXXXXXX") || exit 1
    printf '%s\n' "$1" | awk -v directory="$directory" -f "$SRC_DIR/udp-url.awk" || exit 1
    udp_open "$directory/socket" 0 || exit 1
    "$udp_binary" resolve "$(cat "$directory/host")" "$(cat "$directory/port")" > "$udp_dir/to" || exit 1
    family=$(od -An -j1 -N1 -tu1 "$udp_dir/to" | tr -d ' ')
    [ -f "$work/tracker-key" ] || openssl rand 4 > "$work/tracker-key" || exit 1
    openssl rand 4 > "$udp_dir/announce-id" || exit 1
    udp_now=$(transport_now "$udp_binary") || exit 1
    udp_end=$((udp_now+$6*1000))
    issued=0; attempt=0
    while [ "$udp_now" -lt "$udp_end" ]; do
        if [ "$issued" -eq 0 ] || ! udp_codec /dev/null -v mode=valid -v now="$udp_now" -v issued="$issued"; then
            issued=0
            openssl rand 4 > "$udp_dir/transaction" || exit 1
            transaction=$(od -An -v -tu1 "$udp_dir/transaction" | awk '{for(i=1;i<=NF;i++) n=n*256+$i} END{printf "%.0f",n}')
            udp_codec "$udp_dir/transaction" -v mode=connect > "$udp_dir/request" || exit 1
            action=0; status=0; udp_exchange || status=$?
            if [ "$status" -eq 0 ]; then issued=$(transport_now "$udp_binary")
            elif [ "$status" -ne 2 ]; then exit 1
            fi
        fi
        if [ "$issued" -gt 0 ]; then
            { cat "$udp_dir/cookie" "$udp_dir/announce-id" "$work/info-sha" "$work/peer-id" "$work/tracker-key"; } > "$udp_dir/fields"
            transaction=$(od -An -v -tu1 "$udp_dir/announce-id" | awk '{for(i=1;i<=NF;i++) n=n*256+$i} END{printf "%.0f",n}')
            udp_codec "$udp_dir/fields" -v mode=announce -v event="$2" -v left="$3" -v uploaded="$4" \
                -v port="$5" -v url="$(cat "$directory/url-data")" > "$udp_dir/request" || exit 1
            action=1; status=0; udp_exchange || status=$?
            if [ "$status" -eq 0 ]; then
                cat "$udp_dir/interval" > "$7"
                cat "$udp_dir/peers"
                exit 0
            elif [ "$status" -ne 2 ]; then exit 1
            fi
        fi
        attempt=$((attempt+1)); [ "$attempt" -le 8 ] || attempt=8
        udp_now=$(transport_now "$udp_binary") || exit 1
    done
    exit 1
)
