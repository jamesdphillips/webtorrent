LIB_DIR=$SRC_DIR/../lib
. "$LIB_DIR/native/build-transport.sh"
[ "$#" -eq 1 ] && [ -n "$1" ] || { printf "Usage: webtorrent-build-transport OUTPUT\n" >&2; exit 1; }
build_transport_exec "$@"
