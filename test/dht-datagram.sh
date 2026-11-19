set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C; export LC_ALL
LIB_DIR=$PWD/lib
. ./test/dht-helper.sh
. ./lib/native/datagram.sh
udp_binary=$work/udp
server= udp_pid= udp_reader=
cleanup() {
    if [ -n "$server" ]; then kill "$server" 2>/dev/null || :; wait "$server" 2>/dev/null || :; fi
    udp_close
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' 1 2 15
bin/webtorrent-build-datagram "$udp_binary"
printf 'M 0 0 1 4 1000 %s 0 0\n' "$target" > "$node/state"
(
    trap 'udp_close' 0
    trap 'exit 1' 1 2 15
    udp_open "$work/server" 0
    cp "$udp_dir/local" "$work/ready"
    for query in 1 2 3 4 5; do
        udp_timeout 5000
        udp_receive
        cp "$udp_dir/packet" "$work/input"
        step
        while read -r address message; do
            printf '%s\n' "$address" | unhex > "$work/to"
            printf '%s\n' "$message" | unhex > "$work/send"
            [ "$(wc -c < "$work/send")" -le 1024 ]
            udp_send "$work/to" "$work/send"
        done < "$node/send"
    done
) & server=$!
udp_open "$work/client" 0
attempt=0
while [ ! -s "$work/ready" ]; do
    attempt=$((attempt+1)); [ "$attempt" -le 50 ]; sleep .1
done
port=$(od -An -v -tu1 "$work/ready" | awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{printf "%04x",b[3]*256+b[4]}')
exchange() {
    ep=$(printf '%s\n' "$1" | awk -v p="$port" '{print substr($0,1,5) p substr($0,10)}')
    printf '%s\n' "$ep" | unhex > "$work/destination"
    cat > "$work/request"
    udp_timeout 3000
    udp_send "$work/destination" "$work/request"
    udp_receive
    od -An -v -tu1 "$udp_dir/body" > "$work/reply-bytes"
}
printf 'd1:ad2:id20:mnopqrstuvwxyz123456e1:q4:ping1:t2:aa1:y1:qe' | exchange "$v4"
printf 'd1:rd2:id20:abcdefghij0123456789e1:t2:aa1:y1:re' > "$work/want"
cmp "$work/want" "$udp_dir/body"
printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz123456e1:q9:get_peers1:t2:aa1:y1:qe' | exchange "$v4"
cat > "$work/token.awk" <<'AWK'
END{r=b_parse(0);if(b_hex(b_field[b_field[r,"r"],"token"])!="00ff01")exit 1}
AWK
awk -f lib/core/bencode.awk -f "$work/token.awk" "$work/reply-bytes"
for pair in "$v4 bad" "$v6 good"; do
    set -- $pair
    if [ "$2" = good ]; then tok='\000\377\001'; else tok=bad; fi
    printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz1234564:porti6882e5:token3:%be1:q13:announce_peer1:t2:aa1:y1:qe' "$tok" | exchange "$1"
    if [ "$2" = good ]; then cmp "$work/want" "$udp_dir/body"
    else grep -a 'i203e' "$udp_dir/body" >/dev/null
    fi
done
printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz123456e1:q9:get_peers1:t2:aa1:y1:qe' | exchange "$v6"
cat > "$work/values.awk" <<'AWK'
END{r=b_parse(0);v=b_field[b_field[r,"r"],"values"];if(b_count[v]!=1 || b_hex(b_item[v,1])!="000000000000000000000000000000011ae2")exit 1}
AWK
awk -f lib/core/bencode.awk -f "$work/values.awk" "$work/reply-bytes"
wait "$server"; server=
printf 'PASS: DHT queries and binary replies over real IPv4/IPv6 UDP sockets\n'
