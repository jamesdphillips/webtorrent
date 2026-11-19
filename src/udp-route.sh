LIB_DIR=$SRC_DIR/../lib
. "$LIB_DIR/ice/route.sh"
case ${1-}:$# in in:8|out:3) ;; *) printf "Usage: webtorrent-udp-route in SEND LOCK DTLS USER PASS PEER_IP PEER_PORT | out SEND LOCK\n" >&2; exit 1 ;; esac
udp_route_exec "$@"
