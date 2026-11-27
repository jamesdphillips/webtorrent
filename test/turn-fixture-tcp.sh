. "$ICE_ROOT/turn-stream-send.sh"
udp_open() {
    udp_dir=$1;turn_stream=$1
    mkdir "$udp_dir" "$udp_dir/rx"
    cp "$root/tcp-server-address" "$udp_dir/local"
    ln -s "$root/tcp-client-address" "$udp_dir/server"
    exec 4<&0
    "${ICE_PEER_SHELL-dash}" "$ICE_ROOT/turn-stream-reader.sh" "$udp_dir" "$$" "$udp_binary" raw \
        <&4 4<&- >"$root/tcp-reader.log" 2>&1 &udp_pid=$!
    exec 4<&-
    turn_stream_reader=$udp_pid;stream_control=0;stream_data=0;stream_streak=0;fixture_timeout=25
}
udp_send(){ udp_same_peer "$1" "$root/tcp-client-address" && cat "$2"; }
udp_timeout(){ fixture_timeout=$1; }
udp_receive(){ if [ ! -f "$root/tcp-client-address" ];then sleep .025;return 2;fi;turn_stream_read "$fixture_timeout"; }
udp_close(){ stop_children "$udp_pid";udp_pid=; }
