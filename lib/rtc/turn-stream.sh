. "$LIB_DIR/native/build-transport.sh"
. "$LIB_DIR/core/frame.sh"
. "$ICE_ROOT/turn-stream-send.sh"
. "$ICE_ROOT/tcp-frame-send.sh"
turn_stream_open() {
	[ "$#" -ge 5 ]&&[ "$#" -le 9 ]||return 1
	case $5 in tcp|tls) ;;*) return 1;;esac
	case $3 in ''|-|*[!A-Za-z0-9.:%_-]*) return 1;;esac
	for tcp_port in "$4" "${9-0}";do
		case $tcp_port in ''|*[!0-9]*|??????*) return 1;;esac
		[ "$tcp_port" -le 65535 ]||return 1
	done
	[ "$4" -gt 0 ]&&{ [ "$#" -lt 9 ]||[ -n "$8" ]; }||return 1
	wire_mode=$5;tls_name=-
	if [ "$5" = tls ];then
		wire_mode=tls-name;tls_name=${6-$3}
		case $tls_name in ''|-|*[!A-Za-z0-9.:%_-]*) return 1;;esac
	fi
	turn_stream=$1;turn_transport=$5;turn_stream_reader=;udp_pid=;udp_reader=
	mkdir "$turn_stream" "$turn_stream/tx" "$turn_stream/rx"||return 1
	cp "$2" "$turn_stream/server"||return 1
	[ "$(wc -c <"$turn_stream/server")" -eq 28 ]||return 1
	build_transport "$turn_stream/pipe"||return 1
	mkfifo "$turn_stream/input" "$turn_stream/output"||return 1
	exec 7<>"$turn_stream/input"||return 1
	"$turn_stream/pipe" "$3" "$4" "$wire_mode" dtls_verify dtls_state dtls_receive "$tls_name" ${8:+"$8" "${9-0}"} + \
		<"$turn_stream/input" >"$turn_stream/output" 7>&- 8<&- 2>"$turn_stream/client.log" &udp_pid=$!
	"${ICE_PEER_SHELL-dash}" "$ICE_ROOT/turn-stream-reader.sh" "$turn_stream" "$$" "$udp_binary" native "${7-turn-stream.awk}" \
		<"$turn_stream/output" 7>&- 8<&- >"$turn_stream/reader.log" 2>&1 &turn_stream_reader=$!
	tcp_limit=$(($(transport_now "$udp_binary")+15000)) || return 1
	until [ -f "$turn_stream/ready" ];do
		[ ! -f "$turn_stream/failed" ]&&kill -0 "$udp_pid"&&kill -0 "$turn_stream_reader"||return 1
		[ "$(transport_now "$udp_binary")" -lt "$tcp_limit" ]||return 1;sleep .025
	done
	exec 7>"$turn_stream/input"||return 1
	udp_dir=$turn_stream;turn_certificate_name=$tls_name;stream_control=0;stream_data=0;stream_streak=0
}
turn_stream_close() {
	exec 7>&-
	stop_children "$udp_pid" "$turn_stream_reader"
	udp_pid=;turn_stream_reader=
}
