LIB_DIR=$SRC_DIR/../lib
. "$LIB_DIR/ice/reply.sh"
[ "$#" -eq 4 ] || { printf "Usage: webtorrent-stun-reply USERNAME PASSWORD PEER_IPV4 PEER_PORT\n" >&2; exit 1; }
stun_reply_exec "$@"
