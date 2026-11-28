build_transport() ( build_transport_exec "$@"; )
build_transport_exec() {
 set -eu
 . "$LIB_DIR/native/build.sh"
 native_build transport "$@"
}
