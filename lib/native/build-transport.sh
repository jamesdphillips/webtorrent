build_transport() ( build_transport_exec "$@"; )
build_transport_exec() {
	set -eu
	. "$LIB_DIR/native/build.sh"
	native_build_open "$@"
	. "$LIB_DIR/native/cache.sh"
	native_cache_open transport || exit 1
	if native_cache_hit;then native_cache_copy;return;fi
	[ -n "$native_compiler" ] || { printf 'webtorrent: initial native build needs the sibling shcc compiler\n' >&2;exit 1; }
	for file in "$LIB_DIR/native/os-io.c" "$LIB_DIR/native/os-block.c" "$LIB_DIR/native/dtls-verify.c" "$LIB_DIR/native/dtls-client.c"; do
		c_source "$file" > "$work/${file##*/}" || exit 1
	done
	sdk=$(xcrun --show-sdk-path) || exit 1
	for framework in Security Network CoreFoundation; do
		ln -s "$sdk/System/Library/Frameworks/$framework.framework/$framework.tbd" "$work/lib$framework.tbd" || exit 1
	done
	"$LIB_DIR/../../shcc-cli/bin/cc" -native "$work/os-io.c" "$work/os-block.c" \
		"$work/dtls-verify.c" "$work/dtls-client.c" \
		-L "$work" -lSecurity -lNetwork -lCoreFoundation -o "$work/transport" || exit 1
	native_cache_publish "$work/transport" && native_cache_copy || exit 1
}
