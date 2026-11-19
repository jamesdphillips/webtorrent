set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/pool.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pool-finish.XXXXXXXX")
peer_jobs=
trap 'stop_children $peer_jobs;rm -rf "$work"' 0
transport_now() { printf '1000\n'; }
num_pieces=1;piece_length=2;total=2
mkdir "$work/pieces"
printf 'hash\n' > "$work/hashes"
printf '127.0.0.1 1 -\n' > "$work/peers"
peer_pool_launch() {
    : > "$pool_dir/ready"
    sleep 60 & pool_pid=$!
}
peer_pool_assign() {
    # Another worker completes the last piece after the loop's completion scan.
    printf hi > "$work/pieces/0"
    return 1
}
peer_pool_run
[ "$(cat "$work/pieces/0")" = hi ]
printf 'PASS: a final piece published during task assignment still completes the pool\n'
