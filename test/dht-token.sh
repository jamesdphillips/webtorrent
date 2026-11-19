set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d /tmp/webtorrent-dht-token-test.XXXXXXXX)
trap 'rm -rf "$work"' 0
dir=$work
. ./lib/dht/token.sh
native=$work/udp
bin/webtorrent-build-datagram "$native"
cd "$work"
"$native" resolve 127.0.0.1 6881 > "$work/from"
"$native" resolve 127.0.0.1 6882 > "$work/new-port"
"$native" resolve ::1 6881 > "$work/new-ip"
dht_tokens "$work/from" 1000
first=$current_token
[ "${#first}" -eq 17 ] && [ -z "$previous_token" ]
dht_tokens "$work/new-port" 1001
[ "$current_token" = "$first" ]
dht_tokens "$work/new-ip" 1002
[ "$current_token" != "$first" ]
dht_tokens "$work/from" 300999
[ "$current_token" = "$first" ] && [ -z "$previous_token" ]
dht_tokens "$work/from" 301000
second=$current_token
[ "$second" != "$first" ] && [ "$previous_token" = "$first" ]
dht_tokens "$work/from" 601000
[ "$current_token" != "$second" ] && [ "$previous_token" = "$second" ]
third=$current_token
dht_tokens "$work/from" 1201000
[ "$current_token" != "$third" ] && [ -z "$previous_token" ]
openssl() { return 1; }
if dht_token "$secret" > "$work/bad"; then exit 1; fi
[ ! -s "$work/bad" ]
openssl() { printf 'not-a-digest\n'; }
if dht_token "$secret" > "$work/bad"; then exit 1; fi
[ ! -s "$work/bad" ]
printf 'PASS: IP-bound port-independent DHT tokens, 5-minute rotation, expiry, crypto errors\n'
