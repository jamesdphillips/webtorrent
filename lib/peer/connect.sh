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
