# Shared fixtures for the DHT packet and routing checks.
work=$(mktemp -d /tmp/webtorrent-dht-proof.XXXXXXXX)
trap 'rm -rf "$work"' 0
own=x6162636465666768696a30313233343536373839
target=x6d6e6f707172737475767778797a313233343536
v4=x10021ae17f0000010000000000000000000000000000000000000000
v6=x1c1e1ae1000000000000000000000000000000000000000100000000
node=$work/node; mkdir "$node"; : > "$node/bootstrap"
now=1000; mode=packet; current=x00ff01; previous=x0100; listen=0
unhex() { awk '{for(i=2;i<=length($0);i+=2)printf "%c",(index("0123456789abcdef",substr($0,i,1))-1)*16+index("0123456789abcdef",substr($0,i+1,1))-1}'; }
packet() { printf '%s\n' "$1" | unhex > "$work/input"; cat >> "$work/input"; }
step() {
 od -An -v -tu1 "$work/input" > "$work/bytes"
 awk -v dir="$node" -v own="$own" -v target="$target" -v now="$now" -v mode="$mode" -v seed=1 -v listen="$listen" \
 -v current_token="$current" -v previous_token="$previous" -f lib/core/bytes.awk -f lib/core/bencode.awk \
 -f lib/dht/wire.awk -f lib/dht/table.awk -f lib/dht/packet.awk -f lib/dht/step.awk "$@" "$work/bytes" || return 1
 mv "$node/next" "$node/state"
 if [ -s "$node/ready-next" ]; then mv "$node/ready-next" "$node/ready"; fi
 awk '{print $2}' "$node/send" | unhex > "$work/reply"
}
