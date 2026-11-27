set -eu
LIB_DIR=${LIB_DIR:?};ICE_ROOT=${ICE_ROOT:?};export LC_ALL=C
. "$LIB_DIR/native/datagram.sh"
root=$1;udp_binary=$root/udp;udp_pid= udp_reader=
trap udp_close 0
trap 'exit 143' INT HUP TERM
peer_host=${TURN_FIXTURE_PEER_HOST-127.0.0.1}
case $peer_host in 127.0.0.1|::1) ;;*) exit 1;;esac
"$udp_binary" resolve "$peer_host" 0 >"$root/peer-bind"
udp_open "$root/peer-socket" 0 "$root/peer-bind"
od -An -v -tu1 "$udp_dir/local" | awk -f "$ICE_ROOT/endpoint.awk" >"$root/peer-endpoint"
: >"$root/peer-ready"
for copy in 1 2;do
    udp_timeout 120000;udp_receive
    udp_send "$udp_dir/from" "$udp_dir/body"
    wc -c <"$udp_dir/body" >>"$root/peer-bytes"
done
