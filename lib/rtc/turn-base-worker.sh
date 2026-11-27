set -eu
. "$LIB_DIR/ice/hosts.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/agent-helper.sh"
. "$ICE_ROOT/base-consent.sh"
. "$ICE_ROOT/base-input.sh"
. "$ICE_ROOT/turn-session.sh"
. "$ICE_ROOT/turn-base-io.sh"
. "$ICE_ROOT/turn-base-record.sh"
. "$ICE_ROOT/turn-socket.sh"
base=$1;root=$base;host=$2;preference=$3;foundation=$4;owner=$5;udp_binary=$6;config=$7
udp_pid= udp_reader= guard= native_guard= writer= writer_guard=
cleanup(){ trap '' INT HUP TERM;stop_children "$guard" "$native_guard";turn_socket_close; }
trap cleanup 0
trap 'exit 143' INT HUP TERM
mkdir "$base" "$base/in" "$base/out" "$base/host"
printf '%s\n' "$$" >"$base/worker-pid"
cp "$base/worker-pid" "$base/owner-pid"
: >"$base/optional"
[ "${ICE_REQUIRE_CONSENT-no}" != yes ]||: >"$base/consent-required"
turn_socket_open
(exec 7>&- 8<&-;watch_parent "$owner" "$$") &guard=$!
(exec 7>&-;base_native_guard "$$") &native_guard=$!
printf '%s\n' "$udp_pid" "$guard" "$native_guard" >"$base/actors"
turn_client_init "$base/session" "$base/server-address" "$config"
turn_guard_pid=$native_guard
captured=0;dropped=0;turn_out_index=0
base_input_open
printf '0\n' >"$base/controller-in";printf '0\n' >"$base/controller-out"
relay_family=${local_endpoint%%:*}
if [ -f "$config/relay-family" ];then relay_family=$(cat "$config/relay-family");fi
turn_allocate "$relay_family"
echo "$turn_transport" >"$base/transport"
turn_base_record
: >"$base/ready"
while [ ! -f "$base/stop" ];do
	turn_pump
	turn_base_permission
	if [ "$(transport_now "$udp_binary")" -ge "$turn_refresh_due" ];then turn_refresh 600;fi
	code=0;turn_packet_read 10||code=$?
	case $code in
		0) if udp_same_peer "$udp_dir/from" "$turn_dir/server";then turn_store_data;fi;;
		2) ;;*) exit 1;;
	esac
done
turn_rpc_deadline=$(($(transport_now "$udp_binary")+2000))
turn_refresh 0||:
