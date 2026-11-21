. "$ICE_ROOT/stream-write.sh"
turn_stream_send() {
    udp_same_peer "$1" "$turn_stream/server" || return 1
    stream_length=$(wc -c <"$2") || return 1
    [ "$stream_length" -ge 20 ] && [ "$stream_length" -le 65552 ] || return 1
    stream_write "$turn_stream" "$2"
}
turn_stream_read() {
    stream_limit=$(($(transport_now "$udp_binary")+$1)) || return 1
    while :;do
        [ ! -f "$turn_stream/failed" ] || return 1
        stream_lane=control
        if [ ! -s "$turn_stream/control$stream_control.ready" ] || [ "$stream_streak" -ge 4 ];then
            [ ! -s "$turn_stream/data$stream_data.ready" ] || stream_lane=data
        fi
        stream_slot=$stream_control;[ "$stream_lane" != data ] || stream_slot=$stream_data
        stream_path=$turn_stream/$stream_lane$stream_slot
        if [ -s "$stream_path.ready" ] && read -r udp_received <"$stream_path.ready";then
            cp "$stream_path.body" "$udp_dir/body" && cp "$turn_stream/server" "$udp_dir/from" || return 1
            rm "$stream_path.ready" "$stream_path.body" || return 1
            if [ "$stream_lane" = data ];then stream_data=$(((stream_data+1)%32));stream_streak=0
            else stream_control=$(((stream_control+1)%32));stream_streak=$((stream_streak+1));fi
            return 0
        fi
        [ ! -f "$turn_stream/ended" ] && kill -0 "$udp_pid" && kill -0 "$turn_stream_reader" || return 1
        [ "$(transport_now "$udp_binary")" -lt "$stream_limit" ] || return 2
        sleep .01
    done
}
