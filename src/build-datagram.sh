set -eu
[ "$#" -eq 1 ] && [ -n "$1" ] || { printf 'Usage: build-datagram OUTPUT\n' >&2; exit 1; }
case $1 in /*) output=$1 ;; *) output=$PWD/$1 ;; esac
[ ! -d "$output" ] || { printf 'Output must be a file.\n' >&2; exit 1; }
build=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-datagram-build.XXXXXXXX")
trap 'rm -rf "$build"' 0
trap 'exit 143' INT TERM HUP
. "$SRC_DIR/../lib/c-source.sh"
c_source "$SRC_DIR/datagram.c" > "$build/datagram.c"
"$SRC_DIR/../../shcc-cli/bin/cc" -native "$build/datagram.c" -lc -o "$build/datagram"
mv "$build/datagram" "$output"
