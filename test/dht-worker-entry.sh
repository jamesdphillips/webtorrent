set -eu
LIB_DIR=$1; udp_binary=$2; shift 2
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/dht/token.sh"
. "$LIB_DIR/dht/worker.sh"
worker=
trap 'if [ -n "$worker" ]; then kill "$worker" 2>/dev/null || :; wait "$worker" 2>/dev/null || :; fi' 0
trap 'exit 143' HUP INT TERM
dht_worker "$@" & worker=$!
wait "$worker"
