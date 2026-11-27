tcp_frame_send() {
	[ "$#" -ge 2 ]&&[ "$#" -le 3 ]||return 1
	case ${3-native} in native|packet) ;;*) return 1;;esac
	udp_same_peer "$1" "$turn_stream/server"||return 1
	tcp_length=$(wc -c <"$2")||return 1
	[ "$tcp_length" -le 65535 ]||return 1
	awk -v n="$tcp_length" 'BEGIN{printf "%c%c",int(n/256),n%256}' >"$turn_stream/framed"||return 1
	cat "$2" >>"$turn_stream/framed"||return 1
	if [ "${3-native}" = native ];then stream_write "$turn_stream" "$turn_stream/framed"
	else
		cat "$turn_stream/framed" >&7 &tcp_sender=$!
		printf '%s\n' "$tcp_sender" >"$turn_stream/sender"||return 1
		tcp_send_code=0;wait "$tcp_sender"||tcp_send_code=$?
		rm -f "$turn_stream/sender";tcp_sender=
		return "$tcp_send_code"
	fi
}
