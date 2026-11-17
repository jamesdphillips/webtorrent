set -eu
[ "$#" -eq 1 ] && [ -n "$1" ] || { printf 'Usage: build-transport OUTPUT\n' >&2; exit 1; }
case $1 in /*) output=$1 ;; *) output=$PWD/$1 ;; esac
[ ! -d "$output" ] || { printf 'Output must be a file.\n' >&2; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-build.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
. "$SRC_DIR/../lib/c-source.sh"
for file in "$SRC_DIR/../lib/os-block.c" "$SRC_DIR/dtls-verify.c" "$SRC_DIR/dtls-client.c"; do
    c_source "$file" > "$work/${file##*/}"
done
sdk=$(xcrun --show-sdk-path)
for framework in Security Network CoreFoundation; do
    ln -s "$sdk/System/Library/Frameworks/$framework.framework/$framework.tbd" "$work/lib$framework.tbd"
done
"$SRC_DIR/../../shcc-cli/bin/cc" -native "$work/os-block.c" \
    "$work/dtls-verify.c" "$work/dtls-client.c" \
    -L "$work" -lSecurity -lNetwork -lCoreFoundation -lffi -o "$work/transport"
mv "$work/transport" "$output"
printf 'Built transport probe: %s\n' "$output"
