. "$LIB_DIR/native/build-transport.sh"
. "$LIB_DIR/core/frame.sh"
. "$ICE_ROOT/turn-stream-send.sh"
turn_stream_open() {
    [ "$#" -ge 5 ] && [ "$#" -le 7 ] || return 1
    case $5 in tcp|tls) ;;*) return 1;;esac
    case $3 in ''|-|*[!A-Za-z0-9.:%_-]*) return 1;;esac
    case $4 in ''|*[!0-9]*|??????*) return 1;;esac
    [ "$4" -gt 0 ] && [ "$4" -le 65535 ] || return 1
    stream_mode=$5;stream_name=-
    if [ "$5" = tls ];then
        stream_mode=tls-name;stream_name=${6-$3}
        case $stream_name in ''|-|*[!A-Za-z0-9.:%_-]*) return 1;;esac
    fi
    turn_stream=$1;turn_transport=$5;turn_stream_reader=;udp_pid=;udp_reader=
    mkdir "$turn_stream" "$turn_stream/tx" "$turn_stream/rx" || return 1
    cp "$2" "$turn_stream/server" || return 1
    [ "$(wc -c <"$turn_stream/server")" -eq 28 ] || return 1
    build_transport "$turn_stream/pipe" || return 1
    mkfifo "$turn_stream/input" "$turn_stream/output" || return 1
    exec 7<>"$turn_stream/input" || return 1
    "$turn_stream/pipe" "$3" "$4" "$stream_mode" dtls_verify dtls_state dtls_receive "$stream_name" + \
        <"$turn_stream/input" >"$turn_stream/output" 7>&- 8<&- 2>"$turn_stream/client.log" &udp_pid=$!
    "${ICE_PEER_SHELL-dash}" "$ICE_ROOT/turn-stream-reader.sh" "$turn_stream" "$$" "$udp_binary" native "${7-turn-stream.awk}" \
        <"$turn_stream/output" 7>&- 8<&- >"$turn_stream/reader.log" 2>&1 &turn_stream_reader=$!
    stream_open_limit=$(($(transport_now "$udp_binary")+15000)) || return 1
    until [ -f "$turn_stream/ready" ];do
        [ ! -f "$turn_stream/failed" ] && kill -0 "$udp_pid" && kill -0 "$turn_stream_reader" || return 1
        [ "$(transport_now "$udp_binary")" -lt "$stream_open_limit" ] || return 1;sleep .025
    done
    exec 7>"$turn_stream/input" || return 1
    udp_dir=$turn_stream;turn_certificate_name=$stream_name;stream_control=0;stream_data=0;stream_streak=0
}
turn_stream_close() {
    exec 7>&-
    stop_children "$udp_pid" "$turn_stream_reader"
    udp_pid=;turn_stream_reader=
}
