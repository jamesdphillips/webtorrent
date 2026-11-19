set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-clock.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
bin/webtorrent-build-transport "$work/pipe"
. lib/core/clock.sh
first_ms=$(transport_now "$work/pipe")
"$work/pipe" >"$work/first"
sleep 1
"$work/pipe" >"$work/second"
[ "$(wc -c <"$work/first")" -eq 8 ]
[ "$(wc -c <"$work/second")" -eq 8 ]
od -An -v -tu1 "$work/first" "$work/second" | awk '{
    for (i=1; i<=NF; i++) b[++n]=$i
} END {
    for (i=8; i>=1; i--) first=first*256+b[i]
    for (i=16; i>=9; i--) second=second*256+b[i]
    if (n!=16 || first<=0 || second-first<1000000000) exit 1
}'
[ "$(transport_now "$work/pipe")" -gt "$first_ms" ]
printf 'PASS: OS monotonic nanosecond clock, binary width and elapsed time\n'
