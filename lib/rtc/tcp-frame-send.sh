tcp_frame_send() {
	udp_same_peer "$1" "$turn_stream/server"||return 1
	tcp_length=$(wc -c <"$2")||return 1
	[ "$tcp_length" -le 65535 ]||return 1
	awk -v n="$tcp_length" 'BEGIN{printf "%c%c",int(n/256),n%256}' >"$turn_stream/framed"||return 1
	cat "$2" >>"$turn_stream/framed"&&stream_write "$turn_stream" "$turn_stream/framed"
}
