dht_persist() {
    [ -n "$dht_cache" ] && [ -s "$dht_dir/routes" ] || return 0
    cache_temp=$(mktemp "$dht_cache.XXXXXXXX") || return 1
    if cat "$dht_dir/routes" > "$cache_temp" && mv "$cache_temp" "$dht_cache"; then return 0; fi
    rm -f "$cache_temp"; return 1
}
# Run this function as a background job; it owns its shell and descriptors.
dht_worker() {
    set -eu
    umask 077
    dht_dir=$1;dht_cache=$2;dht_own=$3;dht_target=$4;dht_listen=$5
    udp_pid= udp_reader=
    trap 'dht_persist || :; udp_close; : > "$dht_dir/closed"' 0
    trap 'exit 143' HUP INT TERM
    if [ -n "$dht_cache" ] && [ -f "$dht_cache" ]; then cat "$dht_cache" >> "$dht_dir/bootstrap"; fi
    dht_seed=$(od -An -N4 -tu4 /dev/urandom | tr -d ' \n')
    udp_open "$dht_dir/socket" 0 || exit 1
    printf '%s\n' "$udp_pid" > "$dht_dir/native-pid"
    od -An -v -tu1 "$udp_dir/local" | awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{print b[3]*256+b[4]}' > "$dht_dir/port"
    dht_mode=tick;: > "$dht_dir/input"
    dht_secret= dht_previous_token= dht_current_token= dht_issued=0
    while :; do
        # POSIX background jobs retain the launcher's PID in $$.
        kill -0 "$$" 2>/dev/null || exit 0
        dht_now=$(transport_now "$udp_binary") || exit 1
        if [ "$dht_mode" = packet ]; then dht_tokens "$udp_dir/from" "$dht_now" || exit 1; fi
        od -An -v -tu1 "$dht_dir/input" > "$dht_dir/bytes"
        if awk -v dir="$dht_dir" -v own="$dht_own" -v target="$dht_target" -v listen="$dht_listen" \
            -v now="$dht_now" -v mode="$dht_mode" -v seed="$dht_seed" \
            -v current_token="$dht_current_token" -v previous_token="$dht_previous_token" \
            -f "$SRC_DIR/../lib/bytes.awk" -f "$SRC_DIR/../lib/bencode.awk" -f "$SRC_DIR/dht-wire.awk" \
            -f "$SRC_DIR/dht-table.awk" -f "$SRC_DIR/dht-packet.awk" -f "$SRC_DIR/dht-step.awk" "$dht_dir/bytes" 2>/dev/null; then
            mv "$dht_dir/next" "$dht_dir/state"
            mv "$dht_dir/peers-next" "$dht_dir/peers"
            mv "$dht_dir/routes-next" "$dht_dir/routes"
            if [ -s "$dht_dir/ready-next" ]; then mv "$dht_dir/ready-next" "$dht_dir/ready"; fi
            while read -r address message; do
                printf '%s\n' "$address" | dht_unhex > "$dht_dir/to"
                printf '%s\n' "$message" | dht_unhex > "$dht_dir/send-packet"
                udp_send "$dht_dir/to" "$dht_dir/send-packet" || exit 1
            done < "$dht_dir/send"
        fi
        udp_timeout 1000
        if udp_receive; then cp "$udp_dir/packet" "$dht_dir/input"; dht_mode=packet
        else [ "$?" -eq 2 ] || exit 1; : > "$dht_dir/input"; dht_mode=tick
        fi
    done
}
dht_unhex() {
    awk '{for(i=2;i<=length($0);i+=2)printf "%c",(index("0123456789abcdef",substr($0,i,1))-1)*16+index("0123456789abcdef",substr($0,i+1,1))-1}'
}
