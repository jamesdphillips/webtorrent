. "$LIB_DIR/pex/client.sh"
peer_open() {
	rm -f "$work/peer.in" "$work/peer.out"
	mkfifo "$work/peer.in" "$work/peer.out" || return 1
	exec 3<>"$work/peer.in"
	nc -w 30 "$host" "$port" < "$work/peer.in" > "$work/peer.out" 3>&- & net=$!
	exec 4<"$work/peer.out"
}
peer_header() {
	pex_id=0; pex_messages=0; pex_source=peer-$net; pex_ready=yes
	local_dht=$(dht_port) || local_dht=0
	dht_hinted=no
	printf '\023BitTorrent protocol\000\000\000\000\000'
	  if [ "${1-}" = extended ]; then printf '\020'; else printf '\000'; fi
	  printf '\000'
	  if [ "$local_dht" -gt 0 ]; then printf '\001'; else printf '\000'; fi
}
peer_dht() {
	flag=$(od -An -j27 -N1 -tu1 "$work/handshake")
	[ "$local_dht" -eq 0 ] || [ "$((flag%2))" -eq 0 ] || peer_send 9 "$local_dht"
}
peer_hello() {
	{ peer_header "${1-}"
	  cat "$work/info-sha" "$work/peer-id"
	} >&3
	peer_read 68 "$work/handshake" || return 1
	dd if="$work/handshake" bs=1 count=20 2>/dev/null > "$work/protocol"
	printf '\023BitTorrent protocol' > "$work/expected-protocol"
	cmp -s "$work/protocol" "$work/expected-protocol" || return 1
	dd if="$work/handshake" bs=1 skip=28 count=20 2>/dev/null > "$work/remote-sha"
	cmp -s "$work/remote-sha" "$work/info-sha" || return 1
	if [ "$expected_id" != - ]; then
		received_id=$(dd if="$work/handshake" bs=1 skip=48 count=20 2>/dev/null | od -An -v -tx1 | tr -d ' \n')
		[ "$received_id" = "$expected_id" ] || return 1
	fi
	peer_dht
}
peer_extended() {
	peer_send 20 "$1" 0 "$(wc -c < "$2")" && cat "$2" >&3
}
