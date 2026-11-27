set -eu
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/tcp-endpoint.sh"
. "$ICE_ROOT/tcp-listener-loop.sh"
base=$1;children=;pending=;serial=0;guard=
read -r udp_binary <"$base/binary"
read -r owner <"$base/parent"
limit=${ICE_TCP_MAX_CONNECTIONS-32}
case $limit in [1-9]|[12][0-9]|3[0-2]) ;;*) exit 1;;esac
clean(){ trap '' HUP INT TERM;stop_children "$guard";for entry in $children;do stop_children "${entry#*:}";done; }
trap clean 0
trap 'exit 143' HUP INT TERM
peer_shell=$(command -v "${ICE_PEER_SHELL-dash}")
tcp_socket_endpoint "$$" 3 listen >"$base/host/address"
od -An -v -tu1 "$base/host/address"|awk -f "$ICE_ROOT/endpoint.awk" >"$base/endpoint"
read -r host preference foundation <"$base/config"
read -r endpoint <"$base/endpoint"
port=$(printf '%s\n' "$endpoint"|awk -F: '{print $3}')
priority=$((90*16777216+(32768+preference)*256+255))
printf 'candidate:tp%s 1 TCP %s %s %s typ host tcptype passive\n' "$foundation" "$priority" "$host" "$port" >"$base/host/candidate"
printf '%s\n' "$$" >"$base/owner-pid"
(exec 3>&-;watch_parent "$owner" "$$") &guard=$!
: >"$base/ready"
while [ ! -f "$base/stop" ];do
 tcp_listener_reap
 tcp_listener_accept
 sleep .025
done
