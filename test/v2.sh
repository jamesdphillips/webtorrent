set -eu
cd "$(dirname "$0")/.."
V2_PROJECT=$PWD;V2_TEST_DIR=$PWD/test/v2
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-v2-suite.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
V2_FIXTURE=$work/fixture;V2_LARGE_PLAN=$work/large/map
export V2_PROJECT V2_TEST_DIR V2_FIXTURE V2_LARGE_PLAN
dash "$V2_TEST_DIR/fixture.sh"
mkdir "$work/large"
od -An -v -tu1 ref/libtorrent/v2-tests/v2_multiple_files.torrent |
    awk -v dir="$work/large" -f lib/core/utf8.awk -f lib/core/bencode.awk \
        -f lib/core/json.awk -f lib/metainfo/files.awk -f "$V2_TEST_DIR/plan.awk"
for check in check cache-check proof-check transfer-check hash-exchange-check magnet-check large-magnet-check magnet-fault-check hybrid-check;do
    dash "$V2_TEST_DIR/$check.sh"
done
for mode in dht udp;do dash "$V2_TEST_DIR/discovery-check.sh" "$mode";done
for shell in dash /bin/sh;do
    for transport in tcp utp;do dash "$V2_TEST_DIR/outgoing-hash-check.sh" "$shell" "$transport";done
    MERKLE_OWNER_SHELL=$shell dash "$V2_TEST_DIR/proof-owner-check.sh"
    MERKLE_OWNER_SHELL=$shell dash "$V2_TEST_DIR/data-owner-check.sh"
done
dash "$V2_TEST_DIR/proof-cancel-check.sh"
dash "$V2_TEST_DIR/proof-job-check.sh"
