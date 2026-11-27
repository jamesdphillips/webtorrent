set -eu
cd "$(dirname "$0")/.."
. ./test/rtc-failure-snapshot.sh
work=$(mktemp -d /private/tmp/webtorrent-rtc-snapshot.XXXXXXXX)
trap 'rm -rf "$work"' 0
mkdir -p "$work/source/nested dir" "$work/outside"
printf 'owned state\n' >"$work/source/nested dir/value"
printf 'outside state\n' >"$work/outside/value"
mkfifo "$work/source/receive"
ln -s "$work/outside" "$work/source/external"
rtc_failure_snapshot "$work/source" "$work/copy"
cmp "$work/source/nested dir/value" "$work/copy/nested dir/value"
[ ! -e "$work/copy/receive" ]
[ ! -e "$work/copy/external" ]
rtc_failure_snapshot "$work/missing" "$work/absent"
[ ! -e "$work/absent" ]
printf 'PASS: RTC failure snapshots preserve nested regular files without reading FIFOs or following external directories\n'
