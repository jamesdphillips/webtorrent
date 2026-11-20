build_transport() ( build_transport_exec "$@"; )
build_transport_exec() {
	set -eu
	. "$LIB_DIR/native/build.sh"
	native_build_open "$@"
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
