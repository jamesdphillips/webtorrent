set -eu
project=$1;logs=$2;runner=$3
mkdir -p "$logs"
cd "$project"
export WEBTORRENT_DHT=no
PEER_STREAM_SHELL=$runner;SEED_POOL_SHELL=$runner
export PEER_STREAM_SHELL SEED_POOL_SHELL
"$runner" test/peer-stream.sh >"$logs/stream.log" 2>&1
"$runner" test/utp-metadata.sh >"$logs/utp-metadata.log" 2>&1
case $runner in dash) seed_entry=dash;;*) seed_entry=system;;esac
"$runner" test/seed.sh "$seed_entry" utp >"$logs/utp-seed.log" 2>&1
"$runner" test/seed-concurrent.sh >"$logs/concurrent.log" 2>&1
"$runner" test/seed-mixed.sh >"$logs/mixed.log" 2>&1
"$runner" test/peer-download.sh private-exchange >"$logs/private.log" 2>&1
command -v aria2c >"$logs/aria2.path"||exit 1
"$runner" test/peer-interop.sh >"$logs/aria2.log" 2>&1
V2_PROJECT=$PWD;V2_TEST_DIR=$PWD/test/v2;V2_FIXTURE=$logs/v2-fixture
export V2_PROJECT V2_TEST_DIR V2_FIXTURE
"$runner" test/v2/fixture.sh >"$logs/v2-fixture.log" 2>&1
for transport in tcp utp;do
 "$runner" test/v2/outgoing-hash-check.sh "$runner" "$transport" >"$logs/v2-$transport.log" 2>&1
done
