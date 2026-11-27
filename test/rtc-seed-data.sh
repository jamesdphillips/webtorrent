set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;export LIB_DIR
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/rtc/seed-sessions.sh"
. "$LIB_DIR/pex/forward.sh"
base=$(mktemp -d /private/tmp/webtorrent-rtc-seed-data.XXXXXXXX)
trap 'rm -rf "$base"' 0
fail(){ printf 'FAIL: WebRTC seed data %s\n' "$*" >&2;exit 1; }
root=$base/seed;work=$base/worker
mkdir "$root" "$work"
build_datagram "$root/udp-pipe"
printf abcdefghijklmnopqrst >"$root/info-sha"
cp "$root/info-sha" "$root/peer-id"
printf 'ws://127.0.0.1:1/announce\n' >"$root/trackers"
# Prepare real worker data without launching a tracker session.
rtc_seed_session_launch(){ rtc_seed_session=0; }
rtc_seed_prepare
now=$(transport_now "$root/udp-pipe")
printf '%s\n' "$now" >"$rtc_seed_data/now"
peer_clock=$rtc_seed_data/now;pex_root=$rtc_seed_data
private=0;pex_id=2;pex_due=0;pex_scan=0
: >"$work/pex-sent"
# A public stream peer can negotiate PEX even though it has no TCP endpoint.
# Empty discovery still reads the real clock before deferring the next scan.
pex_flush||fail 'cannot poll negotiated PEX'
[ "$pex_scan" -ge "$((now+1000))" ]||fail 'did not defer an empty scan'
[ "$(cat "$rtc_seed_data/peer-id")" = abcdefghijklmnopqrst ]||fail 'lost peer identity'
printf 'PASS: WebRTC seed worker data supports negotiated PEX clock polling and identity\n'
