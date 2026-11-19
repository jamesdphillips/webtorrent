# Private transport overrides: loaded only inside a shared-port DHT worker.
shared_sleep=
udp_open() {
    exec 7>&- 8<&-
    udp_dir=$1;shared_in=0;shared_out=0;shared_timeout=1000
    mkdir -p "$udp_dir" || return 1
    cp "$shared_root/local" "$udp_dir/local" || return 1
    udp_pid=$(cat "$shared_root/socket-pid")
}
udp_close() {
    stop_children "$shared_sleep"
    udp_pid=;udp_reader=
}
udp_timeout() { shared_timeout=$1; }
udp_send() {
    [ "$(wc -c < "$1")" -eq 28 ] && [ "$(wc -c < "$2")" -le 65535 ] || return 1
    [ ! -f "$shared_root/out/$shared_out" ] || return 0
    cat "$1" "$2" > "$shared_root/out/.next" && mv "$shared_root/out/.next" "$shared_root/out/$shared_out" || return 1
    shared_out=$(((shared_out+1)%32))
}
udp_receive() {
    shared_until=$(transport_now "$udp_binary") || return 1
    shared_until=$((shared_until+shared_timeout))
    while [ ! -f "$shared_root/in/$shared_in" ];do
        shared_owner=$(cat "$shared_root/owner") || return 1
        kill -0 "$shared_owner" 2>/dev/null || return 1
        shared_now=$(transport_now "$udp_binary") || return 1
        if [ "$shared_timeout" -ge 0 ] && [ "$shared_now" -ge "$shared_until" ];then return 2;fi
        sleep .025 & shared_sleep=$!
        wait "$shared_sleep" || return 1
        shared_sleep=
    done
    mv "$shared_root/in/$shared_in" "$udp_dir/packet" || return 1
    shared_in=$(((shared_in+1)%32))
    udp_packet
}
