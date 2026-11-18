set -eu
SRC_DIR=$1; udp_binary=$2; shift 2
. "$SRC_DIR/../lib/datagram.sh"
. "$SRC_DIR/../lib/clock.sh"
. "$SRC_DIR/../test/dht-token-prototype.sh"
. "$SRC_DIR/../test/dht-worker-prototype.sh"
worker=
trap 'if [ -n "$worker" ]; then kill "$worker" 2>/dev/null || :; wait "$worker" 2>/dev/null || :; fi' 0
trap 'exit 143' HUP INT TERM
dht_worker "$@" & worker=$!
wait "$worker"
