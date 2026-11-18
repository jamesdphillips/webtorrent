set -eu
cd "$(dirname "$0")/.."
LC_ALL=C; export LC_ALL
aria2=$(command -v aria2c) || { printf 'SKIP: aria2c is not installed\n'; exit 0; }
SRC_DIR=$PWD/src
. ./test/dht-helper.sh
. ./lib/datagram.sh
. ./lib/clock.sh
udp_binary=$work/udp
aria= udp_pid= udp_reader=
cleanup() {
    if [ -n "$aria" ]; then kill "$aria" 2>/dev/null || :; wait "$aria" 2>/dev/null || :; fi
    udp_close
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' 1 2 15
bin/build-datagram "$udp_binary"
port=$(awk -v seed="$$" 'BEGIN{srand(seed);print 30000+int(rand()*30000)}')
"$aria2" --no-conf --console-log-level=warn --summary-interval=0 --dir="$work" --dht-file-path="$work/dht" \
    --enable-dht=true --enable-dht6=false --disable-ipv6=true --dht-listen-port="$port" --listen-port="$port" \
    --dht-entry-point="127.0.0.1:$port" --bt-enable-lpd=false --enable-peer-exchange=false --bt-save-metadata=false \
    --bt-metadata-only=true "magnet:?xt=urn:btih:${target#x}" > "$work/aria.log" 2>&1 & aria=$!
sleep 1
kill -0 "$aria" || { cat "$work/aria.log"; exit 1; }
own=x$(openssl rand -hex 20)
secret=$(openssl rand -hex 20)
"$udp_binary" resolve 127.0.0.1 "$port" > "$work/bootstrap-address"
printf -- '- x%s\n' "$(od -An -v -tx1 "$work/bootstrap-address" | tr -d ' \n')" > "$node/bootstrap"
udp_open "$work/socket" 0
start=$(transport_now "$udp_binary"); now=$start; mode=tick; : > "$work/input"
verified=no
while [ "$((now-start))" -lt 15000 ]; do
    if [ "$mode" = packet ]; then
        od -An -v -tu1 "$udp_dir/from" | awk '
            {for(i=1;i<=NF;i++)b[++n]=$i}
            END{s=b[2]==2?5:9;c=b[2]==2?4:16;for(i=s;i<s+c;i++)printf "%c",b[i]}' > "$work/ip"
        current=x$(openssl dgst -sha256 -mac HMAC -macopt "hexkey:$secret" "$work/ip" | awk '{print substr($NF,1,16)}')
    fi
    step
    if awk '$1=="C" && $4>0 && $7==1 && $9!="-"{found=1}END{exit !found}' "$node/state"; then verified=yes; break; fi
    while read -r address message; do
        printf '%s\n' "$address" | unhex > "$work/to"
        printf '%s\n' "$message" | unhex > "$work/send"
        udp_send "$work/to" "$work/send"
    done < "$node/send"
    udp_timeout 250
    if udp_receive; then cp "$udp_dir/packet" "$work/input"; mode=packet
    else [ "$?" -eq 2 ]; : > "$work/input"; mode=tick
    fi
    now=$(transport_now "$udp_binary")
done
[ "$verified" = yes ] || { cat "$work/aria.log"; exit 1; }
printf 'PASS: independent aria2 DHT bootstrap, verified routing, get_peers token\n'
