peer_transfer() (
	net=
	trap 'stop_children "$net"' 0
	trap 'exit 1' INT HUP TERM
	peer_open && peer_hello || exit 1
	peer_send 2 || exit 1
	choked=yes; known=no
	: > "$work/available"
	messages=0
	while [ "$choked" = yes ]; do
		peer_message || exit 1
	done
	index=0
	while IFS= read -r expected; do
		if [ -f "$work/pieces/$index" ] || { [ "$known" = yes ] && ! grep -Fx "$index" "$work/available" >/dev/null; }; then
			index=$((index+1)); continue
		fi
		remaining=$((total-index*piece_length))
		[ "$remaining" -le "$piece_length" ] || remaining=$piece_length
		sent=0; received=0; messages=0
		rm -rf "$work/blocks"; mkdir "$work/blocks" || exit 1
		: > "$work/piece"
		while [ "$received" -lt "$remaining" ]; do
			while [ "$sent" -lt "$remaining" ] && [ "$((sent-received))" -lt 131072 ]; do
				size=$((remaining-sent)); [ "$size" -le 16384 ] || size=16384
				peer_send 6 "$index" "$sent" "$size" || exit 1
				sent=$((sent+size))
			done
			peer_message || exit 1
			[ "$type" -ne 0 ] || exit 1
			[ "$type" -eq 7 ] || continue
			[ "$length" -ge 9 ] || exit 1
			set -- $(peer_values "$work/message" 2)
			if [ "$1" -lt "$index" ] && [ -f "$work/pieces/$1" ]; then continue; fi
			offset=$2
			[ "$1" -eq "$index" ] && [ "$offset" -lt "$sent" ] && [ "$((offset%16384))" -eq 0 ] || exit 1
			size=$((remaining-offset)); [ "$size" -le 16384 ] || size=16384
			[ "$length" -eq "$((size+9))" ] || exit 1
			[ ! -f "$work/blocks/$offset" ] || continue
			dd if="$work/message" of="$work/piece" bs=1 skip=9 seek="$offset" conv=notrunc 2>/dev/null || exit 1
			: > "$work/blocks/$offset"
			received=$((received+size)); messages=0
		done
		actual=$(openssl dgst -sha1 "$work/piece") || exit 1
		[ "${actual##* }" = "$expected" ] || exit 1
		mv "$work/piece" "$work/pieces/$index" || exit 1
		peer_send 4 "$index" || exit 1
		index=$((index+1))
	done < "$work/hashes"
)
peer_download() {
	. "$SRC_DIR/tracker.sh"
	. "$SRC_DIR/../lib/peer-wire.sh"
	. "$SRC_DIR/../lib/peer-hello.sh"
	tracker_peers || :
	piece_length=$(cat "$work/piece-length")
	num_pieces=$(wc -l < "$work/hashes")
	[ "$piece_length" -le 4294967295 ] && [ "$num_pieces" -le 4294967295 ] || return 1
	mkdir "$work/pieces" || return 1
	rm -f "$work/dht-seen"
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
	dht_peers || break
	done
	return 1
}
