dht_shared_open() {
    dht_shared=$1;dht_in=0;dht_out=0
    (umask 077;mkdir "$dht_shared" && mkdir "$dht_shared/in" "$dht_shared/out") || return 1
    cp "$udp_dir/local" "$dht_shared/local" || return 1
    printf '%s\n' "$$" > "$dht_shared/owner"
    printf '%s\n' "$udp_pid" > "$dht_shared/socket-pid"
}
dht_shared_in() {
    [ -s "$root/dht-pid" ] || return 0
    IFS= read -r shared_pid < "$root/dht-pid"
    [ -n "$shared_pid" ] && kill -0 "$shared_pid" 2>/dev/null || return 0
    [ ! -f "$dht_shared/in/$dht_in" ] || return 0
    cp "$udp_dir/packet" "$dht_shared/in/.next" && mv "$dht_shared/in/.next" "$dht_shared/in/$dht_in" || return 1
    dht_in=$(((dht_in+1)%32))
}
dht_shared_out() {
    shared_batch=0
    while [ "$shared_batch" -lt 8 ] && [ -f "$dht_shared/out/$dht_out" ];do
        mv "$dht_shared/out/$dht_out" "$dht_shared/packet" || return 1
        dht_out=$(((dht_out+1)%32))
        dd if="$dht_shared/packet" of="$dht_shared/to" bs=28 count=1 2>/dev/null || return 1
        dd if="$dht_shared/packet" of="$dht_shared/body" bs=1 skip=28 2>/dev/null || return 1
        udp_send "$dht_shared/to" "$dht_shared/body" || return 1
        shared_batch=$((shared_batch+1))
    done
}
