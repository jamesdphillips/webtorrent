set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc
. "$ICE_ROOT/multi-helper.sh"
work=$(mktemp -d /private/tmp/webtorrent-tcp-abort.XXXXXXXX)
trap 'rm -rf "$work"' 0
cat >"$work/start" <<EOF
init 0 controlling 9000000000000000 abcd abcdefghijklmnopqrstuvwx efgh
local 1 1 4:7f000001:9:0 4:7f000001:9:0 1510000000 local host active
remote 1 1 4:7f000001:4567:0 4:7f000001:4567:0 1500000000 remote host passive
start 100
send 0 000000000000000000000001
EOF
run(){
 { cat "$work/start";[ "$#" -eq 0 ]||printf '%s\n' "$@"; } >"$work/input"
 (ice_multi_awk -v output="$work/output" -v ready="$work/ready" -f "$ICE_ROOT/multi-agent.awk" <"$work/input")
 actual=$(cat "$work/output")
 [ "$actual" = "$expected" ]||{ printf 'FAIL: TCP abort %s != %s\n' "$actual" "$expected" >&2;return 1; }
}
expected=ABORTED;run 'tcp-abort 1:1'
expected=IGNORE;run 'tcp-abort unknown'
expected='STATUS Failed controlling 0 0';run 'tcp-abort 1:1' status
printf 'PASS: unbound TCP check abort retires a failed connect without waiting for reliable-check expiry\n'
