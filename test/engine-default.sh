set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-default.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
if WEBTORRENT_ENGINE=/usr/bin/true dash bin/webtorrent download "$work/missing.torrent" \
    --out "$work/data" >"$work/out" 2>"$work/error"; then exit 1; fi
[ ! -s "$work/out" ] && [ ! -e "$work/data" ]
grep 'readable local torrent' "$work/error" >/dev/null
dash bin/webtorrent --help >"$work/help"
grep 'webtorrent info' "$work/help" >/dev/null
if dash bin/webtorrent-build-transport >"$work/out" 2>"$work/error"; then exit 1; fi
grep Usage "$work/error" >/dev/null
for builder in build-transport build-datagram; do
    if dash "bin/webtorrent-$builder" '' > "$work/out" 2> "$work/error"; then exit 1; fi
    grep Usage "$work/error" >/dev/null
done
if dash bin/webtorrent-build-transport "$work" >"$work/out" 2>"$work/error"; then exit 1; fi
[ ! -e "$work/transport" ]
printf 'PASS: no engine adapter; build needs a file target\n'
