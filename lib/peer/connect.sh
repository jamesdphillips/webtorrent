peer_disconnect() {
	trap '' INT HUP TERM USR1
	stop_children "$read_child"
	read_child=
	if [ "${peer_dial-tcp}" = stream ];then exec 3>&- 4<&-;net=;return;fi
	if [ "${peer_dial-tcp}" = utp ] && [ -n "$net" ];then
		exec 3>&-
		(
			trap - 0
			peer_sleeper=
			trap 'stop_children "$peer_sleeper"' 0
			trap 'exit 143' INT HUP TERM
			sleep 3 & peer_sleeper=$!
			wait "$peer_sleeper" || exit
			kill -TERM "$net" 2>/dev/null || :
		) & peer_close_guard=$!
		wait "$net" || :
		stop_children "$peer_close_guard"
	else stop_children "$net"
	fi
	net=
}
peer_connect() {
	peer_dial=${peer_transport-auto}
	[ "$peer_dial" != auto ] || peer_dial=tcp
	peer_got_hello=no
	: > "$work/handshake"
	peer_open && peer_hello "$@" && return 0
	[ "${peer_transport-auto}" = auto ] && [ "$peer_dial" = tcp ] &&
		[ "$peer_got_hello" = no ] && [ ! -s "$work/handshake" ] || return 1
	stop_children "$read_child" "$net"
	read_child=;net=
	exec 3>&- 4<&-
	peer_dial=utp
	peer_open && peer_hello "$@"
}
peer_open() {
	if [ "$peer_dial" = stream ];then
		case ${peer_stream_owner-} in ''|*[!0-9]*) return 1;;esac
		[ "$peer_stream_owner" -gt 1 ] && kill -0 "$peer_stream_owner" 2>/dev/null || return 1
		net=$peer_stream_owner;exec 3>&1 4<&0;return
	fi
	rm -f "$work/peer.in" "$work/peer.out"
	mkfifo "$work/peer.in" "$work/peer.out" || return 1
	exec 3<>"$work/peer.in"
	if [ "$peer_dial" = utp ];then
		peer_binary=${pool_root:-$work}/udp-pipe
		[ -x "$peer_binary" ] || build_datagram "$peer_binary" || return 1
		rm -rf "$work/utp"
		LIB_DIR=$LIB_DIR /bin/sh -c '. "$LIB_DIR/utp/stream.sh";utp_stream_exec "$@"' utp-stream \
			"$work/utp" connect "$host" "$port" "$peer_binary" < "$work/peer.in" > "$work/peer.out" 3>&- & net=$!
	else
		peer_connect_timeout=30
		[ "${peer_transport-auto}" != auto ] || peer_connect_timeout=2
		nc -w 30 -G "$peer_connect_timeout" "$host" "$port" < "$work/peer.in" > "$work/peer.out" 3>&- & net=$!
	fi
	exec 4<"$work/peer.out"
}
