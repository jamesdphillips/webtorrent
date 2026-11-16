set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-default.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
if WEBTORRENT_ENGINE= dash bin/webtorrent download "$work/missing.torrent" \
    --out "$work/data" >"$work/out" 2>"$work/error"; then exit 1; fi
[ ! -s "$work/out" ] && [ ! -e "$work/data" ]
grep WEBTORRENT_ENGINE "$work/error" >/dev/null
WEBTORRENT_ENGINE= dash bin/webtorrent --help >"$work/help"
grep Usage "$work/help" >/dev/null
if dash bin/build-transport >"$work/out" 2>"$work/error"; then exit 1; fi
grep Usage "$work/error" >/dev/null
if dash bin/build-transport "$work" >"$work/out" 2>"$work/error"; then exit 1; fi
[ ! -e "$work/transport" ]
printf 'PASS: no implicit legacy engine or install; build needs a file target\n'
