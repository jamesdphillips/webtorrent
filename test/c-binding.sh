# Compile and exercise the C ABI using only shcc and existing libraries.
set -eu
cd "$(dirname "$0")/.."
ROOT=$PWD
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-binding.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
libdir=${LIBTORRENT_C_DIR:-$(pkg-config --variable=libdir libtorrent-rasterbar)}
../shcc-cli/bin/cc -native src/engine.c -L "$libdir" \
    -ltorrentc -ltorrent-rasterbar -lc++ -o "$work/engine"
printf hi >"$work/tiny"
{ printf 'd4:infod6:lengthi2e4:name4:tiny12:piece lengthi65536e6:pieces20:'
  openssl dgst -sha1 -binary "$work/tiny"
  printf ee
} >"$work/file.torrent"
# Existing checked data needs no peers; this verifies session, add, status, close.
"$work/engine" "$work/file.torrent" 256 1 0 'C binding failure: %d' "$work"
printf 'PASS: shcc-built C adapter checks local torrent through native C API\n'
