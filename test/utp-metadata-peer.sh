set -eu
LIB_DIR=$PWD/lib;export LIB_DIR
root=$1;port=$2;work=$root/peer
mkdir "$work"
net=;read_child=
. "$LIB_DIR/core/children.sh"
trap 'stop_children "$read_child" "$net"' 0
trap 'exit 143' INT HUP TERM
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
. "$LIB_DIR/peer/metadata.sh"
. "$LIB_DIR/peer/metadata-seed.sh"
. "$LIB_DIR/peer/seed.sh"
dht_port() { return 1; }
private=0;peer_poll=no;num_pieces=1
cp "$root/info" "$work/info"
openssl dgst -sha1 -binary "$work/info" > "$work/info-sha"
printf abcdefghijklmnopqrst > "$work/peer-id"
mkfifo "$work/in" "$work/out"
exec 3<>"$work/out"
/bin/sh -c '. "$LIB_DIR/utp/stream.sh";utp_stream_exec "$@"' utp-stream \
    "$root/stream" listen 127.0.0.1 "$port" "$root/udp" < "$work/out" > "$work/in" 3>&- & net=$!
exec 4<"$work/in"
peer_read 68 "$work/handshake"
seed_exchange
