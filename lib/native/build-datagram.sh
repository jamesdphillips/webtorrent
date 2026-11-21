build_datagram() ( build_datagram_exec "$@"; )
build_datagram_exec() {
	set -eu
	. "$LIB_DIR/native/build.sh"
	native_build_open "$@"
	. "$LIB_DIR/native/cache.sh"
	native_cache_open datagram || exit 1
	if native_cache_hit;then native_cache_copy;return;fi
	[ -n "$native_compiler" ] || { printf 'webtorrent: initial native build needs the sibling shcc compiler\n' >&2;exit 1; }
	c_source "$LIB_DIR/native/datagram.c" > "$work/datagram.c" || exit 1
	c_source "$LIB_DIR/native/os-io.c" > "$work/os-io.c" || exit 1
	"$LIB_DIR/../../shcc-cli/bin/cc" -native "$work/datagram.c" "$work/os-io.c" -lc -o "$work/datagram" || exit 1
	native_cache_publish "$work/datagram" && native_cache_copy || exit 1
}
