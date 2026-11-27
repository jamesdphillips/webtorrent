set -eu
. "$ICE_ROOT/tcp-owner.sh"
base=$1;tcp_host=$2;tcp_port=$3;tcp_source=$4;tcp_parent=$5;udp_binary=$6;tcp_encoding=native
tcp_owner_init
turn_stream_open "$base/stream" "$base/server.address" "$tcp_host" "$tcp_port" tcp - tcp-frame.awk "$tcp_source" 0
tcp_owner_addresses "$udp_pid" -
cmp "$base/server.address" "$base/peer.address"
tcp_owner_run
