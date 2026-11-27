set -eu
. "$ICE_ROOT/tcp-owner.sh"
base=$1;tcp_encoding=packet
read -r tcp_parent <"$base/parent"
read -r udp_binary <"$base/binary"
tcp_owner_init
turn_stream=$base/stream;mkdir "$turn_stream" "$turn_stream/tx" "$turn_stream/rx"
tcp_owner_addresses "$$" 0
cp "$base/peer.address" "$turn_stream/server"
exec 4<&0 7>&1
"${ICE_PEER_SHELL-dash}" "$ICE_ROOT/turn-stream-reader.sh" "$turn_stream" "$$" "$udp_binary" packet tcp-frame.awk \
 <&4 4<&- 7>&- >"$turn_stream/reader.log" 2>&1 &turn_stream_reader=$!
exec 0<&- 4<&- 1>"$base/output.log"
udp_pid=$$;stream_control=0;stream_data=0;stream_streak=0
tcp_owner_run
