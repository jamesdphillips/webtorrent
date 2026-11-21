. "$LIB_DIR/merkle/piece.sh"
. "$LIB_DIR/peer/hashes.sh"
seed_exchange() {
	dd if="$work/handshake" bs=1 count=20 2>/dev/null > "$work/protocol"
	printf '\023BitTorrent protocol' > "$work/expected-protocol"
	cmp -s "$work/protocol" "$work/expected-protocol" || return 1
	dd if="$work/handshake" bs=1 skip=28 count=20 2>/dev/null > "$work/remote-sha"
	cmp -s "$work/remote-sha" "$work/info-sha" || return 1
	if [ "${expected_id--}" != - ];then
		received_id=$(dd if="$work/handshake" bs=1 skip=48 count=20 2>/dev/null | od -An -v -tx1 | tr -d ' \n')
		[ "$received_id" = "$expected_id" ] || return 1
	fi
	{ peer_header extended
	  cat "$work/info-sha" "$work/peer-id"
	} >&3
	peer_dht || return 1
	awk -v count="$num_pieces" '
		BEGIN {
			n=int((count+7)/8)+1; for(i=3;i>=0;i--) {b[i]=n%256;n=int(n/256)}
			for(i=0;i<4;i++) printf "%c",b[i]
			printf "%c",5
			for(i=0;i<count;i+=8) printf "%c",(count-i>=8 ? 255 : 256-2^(8-(count-i)))
		}
	' >&3
	remote_id=0; metadata_size=0; part=0
	flag=$(od -An -j25 -N1 -tu1 "$work/handshake")
	if [ "$((flag/16%2))" -eq 1 ]; then
		peer_metadata_map "$(wc -c < "$work/info" | tr -d ' ')" > "$work/extension"
		peer_extended 0 "$work/extension" || return 1
	fi
	interested=no
	while peer_frame; do
		case $type in
			21) peer_hashes || return 1 ;;
			20) seed_metadata || return 1 ;;
			2) [ "$length" -eq 1 ] || return 1; interested=yes; peer_send 1 || return 1 ;;
			3) [ "$length" -eq 1 ] || return 1; interested=no; peer_send 0 || return 1 ;;
			6) [ "$interested" = yes ] && [ "$length" -eq 13 ] || return 1
			   seed_block || return 1 ;;
		esac
	done
}
seed_block() {
	set -- $(peer_values "$work/message" 3)
	index=$1; offset=$2; size=$3
	[ "$index" -lt "$num_pieces" ] && [ "$size" -gt 0 ] && [ "$size" -le 16384 ] || return 1
	piece_geometry "$index" || return 1
	[ "$((offset+size))" -le "$remaining" ] || return 1
	position=$((position+offset))
	peer_send 7 "$index" "$offset" "$size" || return 1
	dd if="$work/payload" bs=1 skip="$position" count="$size" 2>/dev/null > "$work/seed-block" || return 1
	cat "$work/seed-block" >&3 || return 1
	upload_total=$((upload_total+size))
	printf '%s\n' "$upload_total" > "$work/uploaded-next"
	mv "$work/uploaded-next" "$work/uploaded"
}
