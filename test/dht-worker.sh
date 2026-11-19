set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LIB_DIR=$PWD/lib
LC_ALL=C; export LC_ALL
. ./test/dht-helper.sh
. ./lib/native/datagram.sh
. ./lib/core/clock.sh
. ./lib/dht/token.sh
. ./lib/dht/worker.sh
udp_binary=$work/udp
bin/webtorrent-build-datagram "$udp_binary"
worker_a= worker_b= udp_pid= udp_reader=
cleanup() {
    for child in "$worker_a" "$worker_b"; do
        [ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
    done
    udp_close
    if [ "${KEEP_WORKER:-no}" = yes ]; then printf 'Trace: %s\n' "$work"; else rm -rf "$work"; fi
}
trap cleanup 0
trap 'exit 1' HUP INT TERM
start_worker() { exec "${DHT_WORKER_SHELL:-dash}" ./test/dht-worker-entry.sh "$LIB_DIR" "$udp_binary" "$@"; }
closed_worker() {
    [ -f "$1/closed" ]
    if kill -0 "$(cat "$1/native-pid")" 2>/dev/null; then exit 1; fi
}
stop_worker() { kill "$1"; wait "$1" || :; closed_worker "$2"; }
mkdir "$work/a"; : > "$work/a/bootstrap"
start_worker "$work/a" '' "x$(openssl rand -hex 20)" "$target" 0 & worker_a=$!
tries=0
until [ -s "$work/a/port" ]; do tries=$((tries+1)); [ "$tries" -lt 50 ]; sleep .1; done
server_port=$(cat "$work/a/port")
"$udp_binary" resolve 127.0.0.1 "$server_port" > "$work/server4"
"$udp_binary" resolve ::1 "$server_port" > "$work/server6"
udp_open "$work/client" 0
exchange() {
    cat > "$work/request"
    udp_timeout 3000; udp_send "$1" "$work/request"; udp_receive
    od -An -v -tu1 "$udp_dir/body" > "$work/reply-bytes"
}
get_peers() {
    printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz123456e1:q9:get_peers1:t2:aa1:y1:qe' | exchange "$1"
}
announce() {
    { printf 'd1:ad2:id20:mnopqrstuvwxyz1234569:info_hash20:mnopqrstuvwxyz1234564:porti6888e5:token8:'
      printf '%s\n' "$token" | dht_unhex
      printf 'e1:q13:announce_peer1:t2:aa1:y1:qe'
    } | exchange "$1"
}
cat > "$work/token.awk" <<'AWK'
END{r=b_parse(0);v=b_field[b_field[r,"r"],"token"];if(b_length[v]!=8)exit 1;print "x" b_hex(v)}
AWK
get_peers "$work/server4"
token=$(awk -f lib/core/bencode.awk -f "$work/token.awk" "$work/reply-bytes")
cp "$udp_dir/local" "$work/first-client"
udp_close; udp_open "$work/client2" 0
if cmp -s "$work/first-client" "$udp_dir/local"; then exit 1; fi
announce "$work/server4"
grep -a '1:y1:r' "$udp_dir/body" > /dev/null
get_peers "$work/server6"
other=$(awk -f lib/core/bencode.awk -f "$work/token.awk" "$work/reply-bytes")
[ "$other" != "$token" ]
announce "$work/server6"
grep -a 'i203e' "$udp_dir/body" > /dev/null
mkdir "$work/b"
printf -- '- x%s\n' "$(od -An -v -tx1 "$work/server4" | tr -d ' \n')" > "$work/b/bootstrap"
start_worker "$work/b" "$work/cache" "x$(openssl rand -hex 20)" "$target" 0 & worker_b=$!
tries=0
until [ -s "$work/b/peers" ]; do tries=$((tries+1)); [ "$tries" -lt 100 ]; sleep .1; done
grep '^127.0.0.1 6888 -$' "$work/b/peers" > /dev/null
stop_worker "$worker_b" "$work/b"; worker_b=
[ -s "$work/cache" ]
stop_worker "$worker_a" "$work/a"; worker_a=
# Saved contacts are revalidated, never treated as good merely because cached.
mkdir "$work/c"; : > "$work/c/bootstrap"
start_worker "$work/c" "$work/cache" "x$(openssl rand -hex 20)" "$target" 0 & worker_b=$!
tries=0
until [ -s "$work/c/ready" ]; do tries=$((tries+1)); [ "$tries" -lt 100 ]; sleep .2; done
[ ! -s "$work/c/routes" ]
awk '$1=="C"{n++;if($4>0 || $7)exit 1}END{if(n!=1)exit 1}' "$work/c/state"
# A worker also exits if its launcher is killed without running cleanup.
kill -KILL "$worker_b"; wait "$worker_b" 2>/dev/null || :; worker_b=
tries=0
until [ -f "$work/c/closed" ]; do tries=$((tries+1)); [ "$tries" -lt 50 ]; sleep .1; done
closed_worker "$work/c"
. ./test/dht-cache-restart.sh
printf 'PASS: persistent DHT worker, IP-bound tokens, peer lookup, cache revalidation, clean shutdown\n'
