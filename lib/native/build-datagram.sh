build_datagram() ( build_datagram_exec "$@"; )
build_datagram_exec() {
 set -eu
 . "$LIB_DIR/native/build.sh"
 native_build datagram "$@"
}
