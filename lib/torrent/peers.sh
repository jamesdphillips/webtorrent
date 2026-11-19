peer_download() {
	. "$LIB_DIR/peer/transfer.sh"
	. "$LIB_DIR/tracker/client.sh"
	. "$LIB_DIR/peer/wire.sh"
	. "$LIB_DIR/peer/hello.sh"
	tracker_peers || :
	piece_length=$(cat "$work/piece-length")
	num_pieces=$(wc -l < "$work/hashes")
	[ "$piece_length" -le 4294967295 ] && [ "$num_pieces" -le 4294967295 ] || return 1
	mkdir -p "$work/pieces" || return 1
	rm -f "$work/dht-seen" "$work/pex-seen"
	while :; do
	while read -r host port expected_id; do
		printf 'webtorrent: contacting peer %s:%s\n' "$host" "$port" >&2
		peer_transfer || :
		index=0; : > "$work/payload"
		while [ "$index" -lt "$num_pieces" ] && [ -f "$work/pieces/$index" ]; do
			cat "$work/pieces/$index" >> "$work/payload" || return 1
			index=$((index+1))
		done
		if [ "$index" -eq "$num_pieces" ] && verify_pieces; then
			rm -rf "$work/pieces"
			return 0
		fi
	done < "$work/peers"
	pex_next || dht_peers || break
	done
	return 1
}
