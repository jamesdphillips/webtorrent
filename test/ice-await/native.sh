# Exercise the production native socket queues without DNS or public servers.
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
udp_binary=$work/udp;build_datagram "$udp_binary"
BROWSER_STUN_ENDPOINTS=;BASE_CONTROL_PRIORITY=yes
export BROWSER_STUN_ENDPOINTS BASE_CONTROL_PRIORITY
host=127.0.0.1;[ "$AWAIT_FAMILY" != 6 ]||host=::1
native_jobs=
tcp_agent_native_clean(){ stop_children $native_jobs; }
for side in a b;do
 "$peer_shell" "$ICE_ROOT/base-worker.sh" "$work/socket-$side" "$host" 1000 "native$side" "$$" "$udp_binary" proxy \
  >"$work/socket-$side.log" 2>&1 5>&- 8>&- 9>&- &native_jobs="$native_jobs $!"
done
limit=$(($(transport_now "$udp_binary")+15000))
for side in a b;do
 until [ -f "$work/socket-$side/ready" ];do
  [ "$(transport_now "$udp_binary")" -lt "$limit" ];sleep .01
 done
 read -r endpoint <"$work/socket-$side/endpoint"
 case $side in a) a_source=$endpoint;;b) b_source=$endpoint;;esac
done
TCP_TIME_OFFSET=$(transport_now "$udp_binary")
# Return only bytes received through the real destination socket, authenticated.
wire(){
 wire_source=$1;wire_dest=$2;wire_key=$3;wire_unsigned=$4
 ice_write_hex "$wire_unsigned" >"$work/unsigned"
 ice_seal "$wire_key" <"$work/unsigned" >"$work/sealed"
 target=$a_source;[ "$wire_dest" != b ]||target=$b_source
 ice_route "$target" "$work/target"
 ice_queue_send "$work/socket-$wire_source" "$work/target" "$work/sealed"
 read -r index <"$work/socket-$wire_dest/stun-in"
 limit=$(($(transport_now "$udp_binary")+10000))
 until [ -f "$work/socket-$wire_dest/stun/$index" ];do
  [ "$(transport_now "$udp_binary")" -lt "$limit" ];sleep .01
 done
 mv "$work/socket-$wire_dest/stun/$index" "$work/frame"
 printf '%s\n' "$(((index+1)%32))" >"$work/socket-$wire_dest/stun-in"
 udp_dir=$work;cp "$work/frame" "$work/packet";udp_packet
 observed=$(od -An -v -tu1 "$work/from"|awk -f "$ICE_ROOT/endpoint.awk")
 expected=$a_source;[ "$wire_source" != b ]||expected=$b_source
 check "$observed" "$expected" 'native source endpoint is exact'
}
