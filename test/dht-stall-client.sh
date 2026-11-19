# A paused DHT worker with full queues must not stall another protocol.
held_dht=$(cat "$seed_dir/dht-pid")
kill -STOP "$held_dht"
(
    trap udp_close 0
    trap 'exit 143' INT HUP TERM
    udp_open "$work/flood" 0
    "$udp_binary" resolve 127.0.0.1 "$port" > "$udp_dir/to"
    printf 'd1:ad2:id20:mnopqrstuvwxyz123456e1:q4:ping1:t2:zz1:y1:qe' > "$work/ping"
    n=0
    while [ "$n" -lt 64 ];do udp_send "$udp_dir/to" "$work/ping";n=$((n+1));done
    sleep .1
)
tries=0
until [ "$(find "$seed_dir/dht-shared/in" -type f | wc -l)" -eq 32 ];do
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1
done
bin/webtorrent info "magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$port" --transport utp --no-dht \
    > "$work/json" 2> "$work/error" || { cat "$work/error";exit 1; }
jq -e --arg h "$hash" '.InfoHash==$h' "$work/json" >/dev/null
[ "$(find "$seed_dir/dht-shared/in" -type f | wc -l)" -eq 32 ]
kill -CONT "$held_dht";held_dht=
