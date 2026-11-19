set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-pool.XXXXXXXX")
peer_jobs=;pool_jobs=
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/peer/pool.sh"
trap 'stop_children $peer_jobs;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp-pipe"
peer_pool_launch() {
    dash test/peer-pool-worker.sh "$work" "$1" "$mode" "$gate" 5<&- & pool_pid=$!
}
for mode in good fail;do
    mkdir "$work/pieces" "$work/data" "$work/reports"
    if [ "$mode" = good ];then num_pieces=6;gate=4;else num_pieces=2;gate=2;fi
    piece_length=5;total=$((num_pieces*5))
    : > "$work/hashes";: > "$work/peers"
    index=0
    while [ "$index" -lt "$num_pieces" ];do
        printf 'byte%s' "$index" > "$work/data/$index"
        printf 'hash%s\n' "$index" >> "$work/hashes"
        printf 'peer%s 1 -\n' "$index" >> "$work/peers"
        index=$((index+1))
    done
    peer_pool_run
    index=0
    while [ "$index" -lt "$num_pieces" ];do cmp "$work/data/$index" "$work/pieces/$index";index=$((index+1));done
    set -- "$work"/reports/*
    [ "$#" -eq "$gate" ]
    if [ "$mode" = good ];then
        cat "$work"/reports/* | sort -n > "$work/actual"
        printf '0\n1\n2\n3\n4\n5\n' > "$work/expected"
        cmp "$work/expected" "$work/actual"
    else
        [ "$(wc -l < "$work/reports/2")" -eq 2 ]
    fi
    [ -z "$peer_jobs" ]
    rm -rf "$work/pieces" "$work/data" "$work/reports" "$work/downloads" "$work/owners"
done
printf 'PASS: four concurrent workers, unique piece ownership, failed-worker reassignment\n'
