peer_validate_hello() {
	dd if="$work/handshake" bs=1 count=20 2>/dev/null > "$work/protocol"
	printf '\023BitTorrent protocol' > "$work/expected-protocol"
	cmp -s "$work/protocol" "$work/expected-protocol"||return 1
	dd if="$work/handshake" bs=1 skip=28 count=20 2>/dev/null > "$work/remote-sha"
	cmp -s "$work/remote-sha" "$work/info-sha"||return 1
	if [ "$1" != - ]; then
		received_id=$(dd if="$work/handshake" bs=1 skip=48 count=20 2>/dev/null|od -An -v -tx1|tr -d ' \n')
		[ "$received_id" = "$1" ]||return 1
	fi
}
. "$LIB_DIR/pex/client.sh"
. "$LIB_DIR/peer/connect.sh"
peer_header() {
	pex_id=0; pex_messages=0; pex_source=peer-$net; pex_ready=yes
	local_dht=$(dht_port) || local_dht=0
	dht_hinted=no
	printf '\023BitTorrent protocol\000\000\000\000\000'
	  if [ "${1-}" = extended ]; then printf '\020'; else printf '\000'; fi
	  printf '\000'
	header_flags=0
	[ "$local_dht" -le 0 ]||header_flags=1
	if [ -f "$work/map" ]||[ -f "$work/magnet-v2" ];then header_flags=$((header_flags+16));fi
	awk -v byte="$header_flags" 'BEGIN{printf "%c",byte}'
}
peer_dht() {
	flag=$(od -An -j27 -N1 -tu1 "$work/handshake")
	[ "$local_dht" -eq 0 ]||[ "$((flag%2))" -eq 0 ]||peer_send 9 "$local_dht"
}
peer_greeting() {
	{ peer_header "${1-}"&&cat "$work/info-sha" "$work/peer-id"; } >"$work/greeting"&&cat "$work/greeting" >&3
}
peer_hello() {
	peer_greeting "${1-}"||return 1
	peer_read 68 "$work/handshake"||return 1
	peer_got_hello=yes
	peer_validate_hello "$expected_id"||return 1
	peer_dht
}
peer_extended() {
	peer_send 20 "$1" 0 "$(wc -c < "$2")"&&cat "$2" >&3
}
