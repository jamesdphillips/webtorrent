build_datagram() ( build_datagram_exec "$@"; )
build_datagram_exec() {
	set -eu
	. "$LIB_DIR/native/build.sh"
	native_build_open "$@"
	c_source "$LIB_DIR/native/datagram.c" > "$work/datagram.c" || exit 1
	"$LIB_DIR/../../shcc-cli/bin/cc" -native "$work/datagram.c" -lc -o "$work/datagram" || exit 1
	mv "$work/datagram" "$output" || exit 1
}
