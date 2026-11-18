set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C; export LC_ALL
. ./test/dht-helper.sh
printf -- '- %s\n' "$v4" > "$node/bootstrap"
mode=tick; : > "$work/input"; step
[ "$(wc -l < "$node/send")" -eq 1 ]
tx=$(awk '/^P /{print $2}' "$node/state")
# Bootstrap advertises contacts in both families; neither is trusted yet.
{
 printf 'd1:rd2:id20:mnopqrstuvwxyz1234565:nodes26:0123456789abcdefghij\177\000\000\001\032\3426:nodes638:11111111111111111111'
 printf 'x000000000000000000000000000000011ae3\n' | unhex
 printf 'e1:t4:'; printf '%s\n' "$tx" | unhex; printf '1:y1:re'
} | packet "$v4"
mode=packet; now=1001; step
[ "$(wc -l < "$node/send")" -eq 2 ]
[ "$(wc -l < "$node/routes-next")" -eq 1 ]
[ "$(awk '/^C / && $4==0{n++}END{print n+0}' "$node/state")" -eq 2 ]
# Exhaust the initial node search before the info-hash search begins.
mode=tick; : > "$work/input"; now=5000; step
[ ! -s "$node/send" ]
now=5001; step
tx=$(awk -v ep="$v4" '$1=="P" && $3==ep && $4=="get_peers"{print $2}' "$node/state")
[ -n "$tx" ]
# Hybrid peer lists preserve both compact formats and binary opaque tokens.
{
 printf 'd1:rd2:id20:mnopqrstuvwxyz1234565:token3:\000\377\0016:valuesl6:\177\000\000\001\033\13018:'
 printf 'x000000000000000000000000000000011b59\n' | unhex
 printf 'ee1:t4:'; printf '%s\n' "$tx" | unhex; printf '1:y1:re'
} | packet "$v4"
mode=packet; now=5002; step
[ "$(wc -l < "$node/peers-next")" -eq 2 ]
grep '^127.0.0.1 7000 -$' "$node/peers-next" >/dev/null
grep '^0:0:0:0:0:0:0:1 7001 -$' "$node/peers-next" >/dev/null
# Only a live listening seed announces, using the token from the same node.
mode=tick; : > "$work/input"; now=9000; listen=6888; step
[ -s "$node/ready" ]
[ "$(awk '$1=="P" && $4=="announce_peer"{n++}END{print n+0}' "$node/state")" -eq 1 ]
cat > "$work/announce.awk" <<'AWK'
END{
 r=b_parse(0);a=b_field[r,"a"]
 if(b_hex(b_field[r,"q"])!="616e6e6f756e63655f70656572" || b_value[b_field[a,"port"]]!=6888 || b_hex(b_field[a,"token"])!="00ff01")exit 1
}
AWK
od -An -v -tu1 "$work/reply" > "$work/check-bytes"
awk -f lib/core/bencode.awk -f "$work/announce.awk" "$work/check-bytes"
# At most three outstanding lookup queries per address family.
node=$work/parallel; mkdir "$node"; : > "$node/bootstrap"
for i in 1 2 3 4 5 6 7 8 9 10; do
 printf -- '- x10021ae17f0000%02x0000000000000000000000000000000000000000\n' "$i" >> "$node/bootstrap"
 printf -- '- x1c1e1ae1000000000000000000000000000000000000%04x00000000\n' "$i" >> "$node/bootstrap"
done
now=1000; listen=0; step
[ "$(wc -l < "$node/send")" -eq 6 ]
awk '{if(length($2)>2049)exit 1}' "$node/send"
printf 'PASS: iterative DHT discovery, unverified contacts, hybrid peers, seed announce, bounded parallelism\n'
