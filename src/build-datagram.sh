LIB_DIR=$SRC_DIR/../lib
. "$LIB_DIR/native/build-datagram.sh"
[ "$#" -eq 1 ] && [ -n "$1" ] || { printf "Usage: webtorrent-build-datagram OUTPUT\n" >&2; exit 1; }
build_datagram_exec "$@"
