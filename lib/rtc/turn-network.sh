turn_packet_send() {
    case ${turn_transport-udp} in udp) udp_send "$@";;tcp|tls) turn_stream_send "$@";;*) return 1;;esac
}
turn_packet_read() {
    case ${turn_transport-udp} in
        udp) udp_timeout "$1" || return 1;udp_receive;;
        tcp|tls) turn_stream_read "$1";;*) return 1;;
    esac
}
