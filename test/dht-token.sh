set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d /tmp/webtorrent-dht-token-test.XXXXXXXX)
trap 'rm -rf "$work"' 0
dht_dir=$work
. ./test/dht-token-prototype.sh
native=$work/udp
bin/build-datagram "$native"
"$native" resolve 127.0.0.1 6881 > "$work/from"
"$native" resolve 127.0.0.1 6882 > "$work/new-port"
"$native" resolve ::1 6881 > "$work/new-ip"
dht_tokens "$work/from" 1000
first=$dht_current_token
[ "${#first}" -eq 17 ] && [ -z "$dht_previous_token" ]
dht_tokens "$work/new-port" 1001
[ "$dht_current_token" = "$first" ]
dht_tokens "$work/new-ip" 1002
[ "$dht_current_token" != "$first" ]
dht_tokens "$work/from" 300999
[ "$dht_current_token" = "$first" ] && [ -z "$dht_previous_token" ]
dht_tokens "$work/from" 301000
second=$dht_current_token
[ "$second" != "$first" ] && [ "$dht_previous_token" = "$first" ]
dht_tokens "$work/from" 601000
[ "$dht_current_token" != "$second" ] && [ "$dht_previous_token" = "$second" ]
third=$dht_current_token
dht_tokens "$work/from" 1201000
[ "$dht_current_token" != "$third" ] && [ -z "$dht_previous_token" ]
openssl() { return 1; }
if dht_token "$dht_secret" > "$work/bad"; then exit 1; fi
[ ! -s "$work/bad" ]
openssl() { printf 'not-a-digest\n'; }
if dht_token "$dht_secret" > "$work/bad"; then exit 1; fi
[ ! -s "$work/bad" ]
printf 'PASS: IP-bound port-independent DHT tokens, 5-minute rotation, expiry, crypto errors\n'
