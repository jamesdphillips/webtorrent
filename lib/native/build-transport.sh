build_transport() ( build_transport_exec "$@"; )
build_transport_exec() {
	set -eu
	[ "$#" -eq 1 ] && [ -n "$1" ] || exit 1
	case $1 in /*) output=$1 ;; *) output=$PWD/$1 ;; esac
	[ ! -d "$output" ] || { printf 'Output must be a file.\n' >&2; exit 1; }
	. "$LIB_DIR/core/work.sh"
	work_open webtorrent-build
	. "$LIB_DIR/native/c-source.sh"
	for file in "$LIB_DIR/native/os-block.c" "$LIB_DIR/native/dtls-verify.c" "$LIB_DIR/native/dtls-client.c"; do
		c_source "$file" > "$work/${file##*/}" || exit 1
	done
	sdk=$(xcrun --show-sdk-path) || exit 1
	for framework in Security Network CoreFoundation; do
		ln -s "$sdk/System/Library/Frameworks/$framework.framework/$framework.tbd" "$work/lib$framework.tbd" || exit 1
	done
	"$LIB_DIR/../../shcc-cli/bin/cc" -native "$work/os-block.c" \
		"$work/dtls-verify.c" "$work/dtls-client.c" \
		-L "$work" -lSecurity -lNetwork -lCoreFoundation -o "$work/transport" || exit 1
	mv "$work/transport" "$output" || exit 1
	printf 'Built transport probe: %s\n' "$output"
}
